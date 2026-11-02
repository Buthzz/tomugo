# Contributing to Tomugo

## Commit Message Convention

Tomugo menggunakan **Conventional Commits v1.0.0** — standar industri yang kompatibel dengan
auto-changelog, semantic-release, dan GitHub PR automation.

### Format

```
<type>(<scope>): <subject>

[body]

[footer(s)]
```

#### Rules
- **type** dan **scope** selalu lowercase
- **subject** gunakan imperative, present tense — "add" bukan "added" / "adds"
- **subject** tidak diakhiri titik
- **subject** maksimal 72 karakter
- **body** (opsional) jelaskan *kenapa*, bukan *apa* — pisahkan dari subject dengan 1 baris kosong
- **footer** (opsional) untuk breaking change atau issue reference

---

### Type yang Valid

| Type | Kapan dipakai | Contoh |
|------|--------------|--------|
| `feat` | Fitur baru | `feat(auth): add JWT refresh token` |
| `fix` | Bug fix | `fix(login): resolve null pointer on empty email` |
| `docs` | Dokumentasi saja | `docs(readme): update setup instructions` |
| `style` | Format, whitespace, titik koma — bukan logic | `style(button): fix indentation` |
| `refactor` | Refactor kode — bukan fitur, bukan fix | `refactor(user): extract validation to separate method` |
| `test` | Tambah atau update test | `test(auth): add unit test for refresh token usecase` |
| `chore` | Build process, dependency update, tooling | `chore(deps): upgrade flutter to 3.27` |
| `perf` | Peningkatan performa | `perf(query): add index on users.email` |
| `ci` | CI/CD config | `ci: add security audit workflow` |
| `revert` | Revert commit sebelumnya | `revert: feat(auth): add JWT refresh token` |
| `build` | Build system atau external dependency | `build(docker): optimize multi-stage backend image` |

---

### Scope yang Valid (sesuai project Tomugo)

| Scope | Merujuk ke |
|-------|-----------|
| `auth` | Fitur autentikasi |
| `user` | Fitur user/profil |
| `home` | Halaman home |
| `onboarding` | Halaman onboarding |
| `profile` | Halaman profil |
| `api` | Backend API layer |
| `db` | Database / migration |
| `ui` | UI component / widget |
| `router` | Routing / navigasi |
| `theme` | Tema / design system |
| `config` | Konfigurasi app |
| `infra` | Infrastructure / docker / k8s |
| `ci` | CI/CD pipeline |
| `docs` | Dokumentasi |
| `deps` | Dependency |

---

### Contoh Commit — Lengkap

#### ✅ Benar

```
feat(auth): add login with Google OAuth
```

```
fix(db): handle connection timeout on idle pool

Connection pool was not recovering after 30s idle.
Added pgx HealthCheckPeriod config to ping every 10s.

Closes #42
```

```
feat(auth)!: replace session-based auth with JWT

BREAKING CHANGE: /api/v1/login now returns access_token and
refresh_token instead of session cookie. Clients must update
their auth header to Bearer <token>.

Closes #15
```

```
docs(sprint): add sprint-1 planning notes
```

```
refactor(user): extract email validator to core/utils

Moved duplicated email regex from login_form and register_form
into InputValidator.isValidEmail() utility.
```

```
test(auth): add unit test for logout usecase
```

```
chore(deps): upgrade go-redis from v8 to v9
```

```
ci: add golangci-lint to PR workflow
```

#### ❌ Salah

```
# ❌ tidak ada type
updated login page

# ❌ past tense, tidak ada scope
fixed: Added null check

# ❌ terlalu panjang dan tidak informatif
fix: fixed the bug that was happening when user tried to login and the thing crashed

# ❌ huruf kapital di subject
feat(auth): Add login page

# ❌ titik di akhir subject
feat(auth): add login page.
```

---

### Breaking Change

Jika commit memperkenalkan perubahan yang **tidak backward compatible**, tambahkan `!` setelah
type/scope DAN tulis `BREAKING CHANGE:` di footer:

```
feat(api)!: change user endpoint response structure

BREAKING CHANGE: /api/v1/users now returns { data: User } instead
of User directly. Update all client-side response parsers.
```

---

### Referensi Issue & PR

```
# Tutup issue otomatis saat PR merged ke main
Closes #12
Fixes #34

# Hanya referensi tanpa auto-close
Refs #56
Related to #78
```

---

## Branching Strategy

> Jira project key: **`TGMU`**  
> Selalu sertakan Jira issue key di nama branch agar otomatis trigger Jira transition.

```
main          ← production (protected, merge via PR only)
develop       ← integration branch (protected, merge via PR only)
feature/TGMU-<id>-<short-desc>   ← fitur baru
fix/TGMU-<id>-<short-desc>       ← bug fix
docs/TGMU-<id>-<short-desc>      ← dokumentasi
refactor/TGMU-<id>-<short-desc>  ← refactor
```

**Contoh nama branch:**
```
feature/TGMU-12-auth-login-page
feature/TGMU-23-home-product-list
fix/TGMU-34-null-pointer-on-login
docs/TGMU-45-update-api-spec
refactor/TGMU-56-extract-email-validator
```

### Automation yang terjadi otomatis (GitHub → Jira → Slack)

| Event | Jira Transition | Slack Channel |
|-------|----------------|---------------|
| PR opened | `In Progress` → `In Review` | `#dev-prs` |
| PR review requested | — | `#dev-prs` (tag reviewer) |
| PR merged to `develop` | `In Review` → `In Testing` | `#dev-prs` |
| PR merged to `main` | `In Testing` → `Done` | `#dev-deploy` |
| PR closed (not merged) | → `In Progress` | — |
| CI failed | — | `#dev-alerts` |
| Push to `main` | — | `#dev-deploy` |

---

## Pull Request Rules

1. PR **wajib** di-review minimal **1 orang** sebelum merge
2. PR title mengikuti format commit message yang sama
3. Isi PR description sesuai template di `.github/PULL_REQUEST_TEMPLATE/`
4. Semua CI checks harus **hijau** sebelum merge
5. Branch harus **up-to-date** dengan `develop` sebelum merge
6. **Squash merge** untuk feature branch (1 commit per fitur)
7. **Merge commit** untuk develop → main
