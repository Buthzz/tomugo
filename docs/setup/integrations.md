# Panduan Integrasi Alat Kolaborasi (Jira, GitHub, Slack, MCP)

Dokumen ini memuat konfigurasi integrasi resmi antara Jira Cloud, GitHub Actions, Slack, dan Antigravity MCP.

## Ringkasan Konfigurasi Resmi

| Layanan | Nilai Konfigurasi | Keterangan |
| --- | --- | --- |
| Jira Instance | `https://raflikhiyanuran.atlassian.net` | Domain Jira tim Tomugo |
| Jira Project Key | `TMG` | Kode prefix seluruh tiket |
| Jira Project Name | `TOMUGO` | Papan Scrum proyek |
| Jira Admin / PIC | `mfajarninforutm@gmail.com` | Email akun Atlassian |
| GitHub Repository | `https://github.com/Buthzz/tomugo` | Repositori kode utama |
| Status Board Jira | `To Do`, `In Progress`, `Done` | Kolom status alur kerja |

## 1. Integrasi GitHub ke Jira

Setiap branch yang dibuat wajib mencantumkan kode tiket:
`feature/TMG-<id>-<deskripsi>`

### GitHub Secrets yang Dibutuhkan untuk GitHub Actions
Tambahkan secret di **GitHub Repo > Settings > Secrets and variables > Actions**:

- `JIRA_BASE_URL`: `https://raflikhiyanuran.atlassian.net`
- `JIRA_USER_EMAIL`: `mfajarninforutm@gmail.com`
- `JIRA_API_TOKEN`: *(Token API Atlassian)*
- `SLACK_WEBHOOK_PR`: Webhook untuk kanal `#dev-prs`
- `SLACK_WEBHOOK_CI`: Webhook untuk kanal `#dev-alerts`
- `SLACK_WEBHOOK_DEPLOY`: Webhook untuk kanal `#dev-deploy`

## 2. Integrasi Antigravity Assistant ke Jira (MCP)

Antigravity terhubung ke Jira menggunakan server MCP `mcp-atlassian`.
Lokasi berkas konfigurasi lokal: `~/.gemini/config/mcp_config.json`

```json
{
  "mcpServers": {
    "jira": {
      "command": "uvx",
      "args": [
        "mcp-atlassian"
      ],
      "env": {
        "JIRA_URL": "https://raflikhiyanuran.atlassian.net",
        "JIRA_USERNAME": "mfajarninforutm@gmail.com",
        "JIRA_API_TOKEN": "<ATLASSIAN_API_TOKEN>",
        "JIRA_TOKEN": "<ATLASSIAN_API_TOKEN>"
      }
    }
  }
}
```

## 3. Alur Status Tiket Otomatis

1. **Memulai Pekerjaan**: Pindahkan tiket dari `To Do` ke `In Progress` di Jira.
2. **Pengerjaan & Commit**: Buat branch `feature/TMG-<id>-<deskripsi>`, kerjakan, dan commit dengan pesan `feat(scope): deskripsi (TMG-<id>)`.
3. **Pull Request**: Buka PR ke branch `develop`. GitHub Actions akan mengirim notifikasi ke Slack `#dev-prs`.
4. **Review & Merge**: Setelah PR di-approve dan CI berhasil, merge ke `develop`.
5. **Penyelesaian**: Pindahkan tiket ke kolom `Done` di Jira setelah verifikasi pengujian.
