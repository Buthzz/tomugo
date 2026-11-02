# Setup Integrasi GitHub + Jira + Slack

> **Owner:** Rafli (Scrum Master)  
> Dilakukan sekali di awal project. Semua automation berjalan otomatis setelah ini.

---

## Overview Automation

```
Developer push / buat PR
        │
        ▼
   GitHub Actions
   ┌────────────────────────────────────┐
   │  jira.yml   → Transition Jira issue │
   │  slack.yml  → Kirim notif ke Slack  │
   │  ci.yml     → Test + notif failure  │
   └────────────────────────────────────┘
        │                    │
        ▼                    ▼
   Jira Board           Slack Channel
   (auto move card)     (real-time notif)
```

---

## Step 1 — Setup Jira

### 1.1 Buat Jira Project
1. Login ke [atlassian.com](https://atlassian.com) → buat project baru
2. Project type: **Scrum**
3. Project name: `Tomugo`
4. Project key: **`TGMU`** ← harus sama persis
5. Catat URL: `https://<your-org>.atlassian.net`

### 1.2 Buat Board Columns (Status)
Pastikan status berikut ada di Jira board:

| Status | Deskripsi |
|--------|-----------|
| `Backlog` | Item belum diambil |
| `To Do` | Sprint item siap dikerjakan |
| `In Progress` | Sedang dikerjakan |
| `In Review` | PR sudah dibuat, menunggu review |
| `In Testing` | PR merged ke develop, QA testing |
| `Done` | Merged ke main, selesai |

### 1.3 Buat Jira API Token
1. Buka [id.atlassian.com/manage-profile/security/api-tokens](https://id.atlassian.com/manage-profile/security/api-tokens)
2. **Create API token** → beri nama `github-actions`
3. Salin token → simpan (hanya tampil sekali)

---

## Step 2 — Setup Slack

### 2.1 Buat Slack Workspace & Channels
Buat channel berikut di Slack:

| Channel | Tujuan |
|---------|--------|
| `#dev-prs` | Notif PR opened, merged, review request |
| `#dev-alerts` | Notif CI/CD failure |
| `#dev-deploy` | Notif push ke main & deployment result |

### 2.2 Buat Incoming Webhooks

1. Buka [api.slack.com/apps](https://api.slack.com/apps) → **Create New App** → **From scratch**
2. App name: `Tomugo Bot`
3. Pilih workspace
4. Di sidebar: **Incoming Webhooks** → toggle **On**
5. **Add New Webhook to Workspace**:
   - Buat 3 webhook (satu per channel):
     - `#dev-prs` → salin URL → ini `SLACK_WEBHOOK_PR`
     - `#dev-alerts` → salin URL → ini `SLACK_WEBHOOK_CI`
     - `#dev-deploy` → salin URL → ini `SLACK_WEBHOOK_DEPLOY`

### 2.3 (Opsional) Install Jira App di Slack
1. Di Slack: **Apps** → cari `Jira Cloud` → Install
2. Connect ke Atlassian account
3. Subscribe channel `#dev-prs` ke project `TGMU`
4. Pilih event: issue updated, comment added

---

## Step 3 — Setup GitHub Secrets

Buka: `github.com/Buthzz/tomugo` → **Settings** → **Secrets and variables** → **Actions** → **New repository secret**

Tambahkan semua secret berikut:

| Secret Name | Value | Dari |
|-------------|-------|------|
| `JIRA_BASE_URL` | `https://<org>.atlassian.net` | Jira URL |
| `JIRA_USER_EMAIL` | email Atlassian kamu | Akun Jira |
| `JIRA_API_TOKEN` | token dari Step 1.3 | Atlassian API tokens |
| `SLACK_WEBHOOK_PR` | webhook URL | Step 2.2 (#dev-prs) |
| `SLACK_WEBHOOK_CI` | webhook URL | Step 2.2 (#dev-alerts) |
| `SLACK_WEBHOOK_DEPLOY` | webhook URL | Step 2.2 (#dev-deploy) |

---

## Step 4 — Setup GitHub Branch Protection

Buka: `github.com/Buthzz/tomugo` → **Settings** → **Branches** → **Add rule**

### Protect `main`:
- [x] Require a pull request before merging
- [x] Require approvals: **1**
- [x] Require status checks to pass: `flutter-test`, `go-test`
- [x] Require branches to be up to date before merging
- [x] Do not allow bypassing the above settings

### Protect `develop`:
- [x] Require a pull request before merging
- [x] Require approvals: **1**
- [x] Require status checks to pass: `flutter-test`, `go-test`

---

## Step 5 — Setup GitHub + Jira Official Integration (Opsional)

Untuk development panel di Jira (lihat PR, commits, branches langsung dari Jira):

1. Buka Jira → **Project Settings** → **GitHub** (atau via Atlassian Marketplace)
2. Install **GitHub for Jira** app
3. Connect ke `Buthzz/tomugo`
4. Setiap commit/PR yang mention `TGMU-xxx` otomatis muncul di Jira issue

---

## Cara Kerja Setelah Setup

### Alur normal satu ticket:

```
1. Rafli assign ticket TGMU-42 ke Zakaria di Jira
   → Zakaria terima notif di Slack #dev-alerts (via Jira app)

2. Zakaria buat branch:
   git checkout -b feature/TGMU-42-login-page

3. Zakaria push dan buat PR ke develop
   → GitHub Actions jira.yml jalan:
      TGMU-42 otomatis pindah: "In Progress" → "In Review"
   → Slack #dev-prs dapat notif "New PR opened"

4. Zakaria request review ke Rafli
   → Slack #dev-prs dapat notif "Review Requested @Rafli"

5. Rafli approve & merge PR ke develop
   → GitHub Actions jira.yml jalan:
      TGMU-42 otomatis pindah: "In Review" → "In Testing"
   → Slack #dev-prs dapat notif "PR Merged"

6. Fajar (QA) testing di develop
   → Manual move Jira: "In Testing" → "Done" saat lulus

7. Merge develop ke main saat sprint end
   → Slack #dev-deploy dapat notif "Push to main"
   → Deployment berjalan via CD workflow
```

---

## Troubleshooting

| Problem | Solusi |
|---------|--------|
| Jira transition gagal | Pastikan nama transition di `jira.yml` sama persis dengan nama di Jira board |
| Slack tidak dapat notif | Cek webhook URL di GitHub Secrets, pastikan channel masih ada |
| Branch key tidak terdeteksi | Pastikan format branch: `feature/TGMU-123-desc` (key uppercase) |
| CI tidak jalan | Cek tab **Actions** di GitHub, lihat error log |
