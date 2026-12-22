# 托育人員鼓勵機制試辦計畫 - Supabase 後端

新北市三重區居家托育服務中心

## 專案說明

本 repository 包含系統的 Supabase 後端設定，包括：
- 資料表結構（Schema）
- Row Level Security（RLS）政策
- Views（統計查詢）

前端程式碼請參考：[前端 Repository](https://github.com/baby29760376/baby29760376.github.io)

---

## 資料夾結構

```
supabase/
├── config.toml          # 本地開發設定
├── migrations/
│   └── 20240101_init.sql  # 完整 Schema + RLS 政策
└── seed.sql             # 範例假資料（本地開發用）
```

---

## 快速部署

### 需求

- [Node.js](https://nodejs.org) v18+
- [Supabase CLI](https://supabase.com/docs/guides/cli)
- [Docker Desktop](https://www.docker.com/products/docker-desktop)

### 步驟

**1. 安裝 Supabase CLI**
```bash
npm install -g supabase
```

**2. 建立新的 Supabase 專案**

前往 [https://supabase.com](https://supabase.com) 建立一個新專案。

**3. 執行 Schema**

在 Supabase Dashboard > SQL Editor 執行：
```
supabase/migrations/20240101_init.sql
```

**4. 設定前端環境變數**

在前端的 `js/config.js` 填入你的 Supabase 專案資訊：
```javascript
const SUPABASE_URL = 'https://your-project.supabase.co';
const SUPABASE_ANON_KEY = 'your-anon-key';
```

**5. 建立使用者**

透過 Supabase Dashboard > Authentication > Users 手動建立管理員、托育人員、家長帳號，並在對應資料表新增資料。

---

## 本機開發

在自己電腦上跑一套完整環境（本機 Supabase + 前端），不會連到正式環境。

### 需求

- [Node.js](https://nodejs.org) v18+（用 `npx supabase` 即可，不必全域安裝 CLI）
- [Docker Desktop](https://www.docker.com/products/docker-desktop)（需先啟動）
- Python 3（用來跑前端靜態伺服器）

### 啟動本機 Supabase

```bash
# 第一次執行會下載 Docker image，需要幾分鐘
npx supabase start

# 重建資料庫：重新套用 migrations 並載入 seed.sql 的測試帳號
npx supabase db reset

# 查看本機 API URL、anon key、Studio 網址
npx supabase status

# 用完後關閉
npx supabase stop
```

- API：http://127.0.0.1:54321
- Studio（資料庫管理介面）：http://127.0.0.1:54323
- 信件測試信箱（忘記密碼信等）：http://127.0.0.1:54324

### 啟動前端

前端不會再因為開在 localhost 就自動切換。要連本機 Supabase，請在前端 repository 將範例檔複製為 `js/config.local.js`（已被 gitignore，不會進版控）；刪除該檔即連回正式環境。

```bash
cd baby29760376.github.io
cp js/config.local.example.js js/config.local.js   # 連本機；刪除此檔即連正式環境
python3 -m http.server 3000
```

接著用瀏覽器開啟 http://localhost:3000 。
（埠號 3000 與 `config.toml` 的 `site_url` 一致；若 3000 已被佔用可改用其他埠，但忘記密碼信中的連結會指向 3000。）

### 測試帳號

`seed.sql` 會建立以下假帳號，**所有帳號密碼皆為 `test1234`**，僅限本機使用：

| Email | 身份 | 已改密碼 | 對應托育人員 |
|-------|------|----------|--------------|
| `admin@example.test` | 管理員 | - | - |
| `provider1@example.test` | 托育人員 | 是 | - |
| `provider2@example.test` | 托育人員 | 是 | - |
| `parent1@example.test` | 家長 | 是 | provider1 |
| `parent2@example.test` | 家長 | 是 | provider1、provider2 |
| `parent3@example.test` | 家長 | 否 | provider2 |

`parent3` 尚未改過密碼，登入後會被導向「修改密碼」頁，可用來測試首次登入流程。測過之後執行 `npx supabase db reset` 即可還原。

---

## 資料表說明

| 資料表 | 說明 |
|--------|------|
| `admins` | 管理員帳號 |
| `child_care_providers` | 托育人員資料 |
| `parents` | 家長資料 |
| `parent_provider_assignments` | 家長與托育人員的對應關係 |
| `evaluations` | 家長對托育人員的評價（每人限一次） |
| `parent_comments` | 家長給管理員的留言（每人限一次） |
| `news` | 最新消息 |

## Views

| View | 說明 |
|------|------|
| `provider_evaluation_stats` | 托育人員評價統計（聚合資料，不含個別家長資訊）；不直接開放 API 查詢，請改用 `get_provider_stats()` |

## Functions（RPC）

| Function | 說明 |
|----------|------|
| `get_provider_stats()` | 評價統計：管理員可看全部、托育人員只看自己（`/rest/v1/rpc/get_provider_stats`） |
| `is_admin()` | 目前使用者是否為管理員（供 RLS policy 使用） |

---

## 注意事項

- `seed.sql` 僅含範例假資料，**不含任何真實個資**
- 真實使用者資料請透過 Supabase Dashboard 手動建立
- Supabase API Key 請勿提交至 repository
---

## 維護

- **維護單位**：新北市政府青年局
- **技術維護**：蔡瑋恩 (nelidatsai@gmail.com)
