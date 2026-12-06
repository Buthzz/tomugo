#!/usr/bin/env bash
# Pemindai otomatis kebocoran OSINT, PII, artefak rahasia, dan privasi email commit Git.
# Digunakan baik secara lokal (shift-left) maupun di pipeline CI/CD (GitHub Actions).

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

FAILURES=0

fail() {
  echo "[OSINT-GUARD][GAGAL] $1" >&2
  FAILURES=$((FAILURES + 1))
}

echo "==> [1/4] Memeriksa berkas terlarang (.env, .history, private keys, sertifikat)..."
FORBIDDEN_FILES="$(git ls-files | grep -E '(^|/)\.env($|\.)|(^|/)\.history/|\.pem$|\.key$|\.p12$|\.pfx$|\.jks$|\.keystore$|\.private\.json$' | grep -vE '(^|/)\.env\.example$' || true)"
if [ -n "$FORBIDDEN_FILES" ]; then
  echo "$FORBIDDEN_FILES" >&2
  fail "Ditemukan berkas rahasia/history/sertifikat yang ter-track di Git!"
fi

echo "==> [2/4] Memeriksa kebocoran pola OSINT, PII, NIM, dan token API di codebase..."
python3 - <<'PY' || FAILURES=$((FAILURES + 1))
import re
import subprocess
import sys

tracked = subprocess.check_output(["git", "ls-files"], text=True).splitlines()
skip_ext = (
    ".png", ".jpg", ".jpeg", ".webp", ".gif", ".ico", ".ttf", ".otf",
    ".woff", ".woff2", ".jar", ".keystore", ".aab", ".apk", ".lock", ".pdf",
)

# Konstruksi pola dengan karakter kelas agar tidak menyimpan string PII mentah di skrip.
patterns = [
    ("Email kampus / akademik pribadi", re.compile(r"@student\.trunoj?oyo\.ac\.id", re.I)),
    ("NIM mahasiswa", re.compile(r"\b240411100[0-9]{3}\b")),
    ("Identifier pribadi tim", re.compile(r"(m[f]ajarninforutm|z[a]kariamujur6|a[s]lihmaulanasyadat|a[k]ufajarnugroho|m[i]chaell\.deverell|a[s]lih\.po|@B[u]thzz\b|\bB[u]thzz\b)", re.I)),
    ("Nomor telepon pribadi terekspos", re.compile(r"0[8]58-?5573-?104[89]")),
    ("Cloudflare Account ID / Debug SHA-1 statis", re.compile(r"(e[2]f5dd1d88ee4e696a9ecf75e007051d|5[B]:C3:B1:F0:D9:33:A4:5A:8B:33:67:07:53:8B:0B:08:1B:8F:AE:6B)", re.I)),
    ("Blok Private Key PEM", re.compile(r"-----BEGIN (?:RSA |EC |DSA |OPENSSH )?PRIVATE KEY-----")),
    ("Kredensial Token Cloud / VCS / DB nyata", re.compile(r"(AI[z]a[0-9A-Za-z_-]{20,}|gh[p]_[0-9A-Za-z]{20,}|github_[p]at_[0-9A-Za-z_]{20,}|sk-[o]r-v1-[0-9A-Za-z_-]{20,}|np[g]_[0-9A-Za-z_-]{8,}|AK[I]A[0-9A-Z]{16})")),
    ("URI DB dengan password nyata selain placeholder lokal", re.compile(r"(?:postgres(?:ql)?|mongodb(?:\+srv)?)://(?!user:pass|tomugo:|postgres:postgres|username:password|USER:PASS|<)[^:\s'\"<>]+:[^@\s'\"<>]{8,}@(?!localhost|127\.0\.0\.1|postgres|db\b|host\b|<)")),
    ("Path home developer absolut", re.compile(r"(?<![.\w/])/home/(?!runner\b|app\b|ubuntu\b|node\b|pages\b|widgets\b)[a-zA-Z0-9._-]+/|C:[/\\]+Users[/\\]+(?!developer\b|runneradmin\b|<)[a-zA-Z0-9._-]+", re.I)),
]

hits = []
for rel in tracked:
    if rel.endswith(skip_ext):
        continue
    try:
        data = open(rel, "rb").read()
    except OSError:
        continue
    if b"\x00" in data:
        continue
    text = data.decode("utf-8", errors="replace")
    for idx, line in enumerate(text.splitlines(), 1):
        for label, rx in patterns:
            if rx.search(line):
                hits.append(f"{rel}:{idx} [{label}]")

if hits:
    print("Ditemukan indikasi kebocoran OSINT/PII/kredensial:", file=sys.stderr)
    for h in hits[:30]:
        print(f"  - {h}", file=sys.stderr)
    sys.exit(1)
PY

echo "==> [3/4] Memeriksa privasi email Author & Committer pada riwayat commit Git..."
BAD_COMMITS="$(git log --format='%h %ae%n%h %ce' | awk '
  $2 != "" &&
  $2 != "noreply@github.com" &&
  $2 !~ /@users\.noreply\.github\.com$/ { print }
' | head -n 20 || true)"
if [ -n "$BAD_COMMITS" ]; then
  echo "$BAD_COMMITS" >&2
  fail "Terdapat commit dengan email pribadi non-noreply! Wajib gunakan <id>+<username>@users.noreply.github.com."
fi

echo "==> [4/4] Memeriksa konsistensi versi artefak Frontend & Backend..."
python3 - <<'PY' || FAILURES=$((FAILURES + 1))
import re, sys

pubspec = open("frontend/tomugo_app/pubspec.yaml", encoding="utf-8").read()
cfg = open("frontend/tomugo_app/lib/core/config/app_config.dart", encoding="utf-8").read()

m_pub = re.search(r"^version:\s*([^\s]+)", pubspec, re.M)
m_ver = re.search(r"frontendVersion\s*=\s*String\.fromEnvironment\([^)]*defaultValue:\s*'([^']+)'", cfg, re.S)
m_bld = re.search(r"frontendBuildNumber\s*=\s*String\.fromEnvironment\([^)]*defaultValue:\s*'([^']+)'", cfg, re.S)

pub_v = m_pub.group(1) if m_pub else ""
cfg_v = f"{m_ver.group(1)}+{m_bld.group(1)}" if (m_ver and m_bld) else ""

if not pub_v or pub_v != cfg_v:
    print(f"[OSINT-GUARD][GAGAL] Versi pubspec.yaml ({pub_v}) tidak sinkron dengan AppConfig ({cfg_v}).", file=sys.stderr)
    sys.exit(1)
PY

if [ "$FAILURES" -gt 0 ]; then
  echo "==> [OSINT-GUARD] Ditemukan $FAILURES pelanggaran keamanan/OSINT!" >&2
  exit 1
fi

echo "==> [SUKSES] Seluruh pemeriksaan OSINT, privasi Git, dan keamanan konfigurasi bersih!"
