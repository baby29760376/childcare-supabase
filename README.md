# 數位評價回饋機制（後端）

版本：**v1.0.0**（變更歷程見 [CHANGELOG.md](CHANGELOG.md)）
授權：[MIT](LICENSE)　著作權人：新北市政府青年局

讓家長對居家托育人員給予正向評價與回饋的系統。本系統源自新北市三重區居家托育服務中心的「托育人員鼓勵機制試辦計畫」（2026 年試辦），試辦結束後整理為公開程式，供其他單位取用。

## 專案說明

本 repository 是系統的 Supabase 後端設定，包括：
- 資料表結構（Schema）
- Row Level Security（RLS）政策與欄位權限
- 統計用的 View 與 RPC 函式
- 本機開發用的設定與測試資料

前端程式碼與系統功能、各身分（管理員、托育人員、家長）的操作流程，請見[前端 repository](https://github.com/baby29760376/baby29760376.github.io)。

### 權限設計

- 未登入者只能讀取「最新消息」（`news`），其餘資料都要登入。
- 登入後依帳號所在的資料表判斷身分：`admins`、`child_care_providers`、`parents`。
- 家長只能讀寫自己的評價與留言，且只能評價被分配到的托育人員；每位托育人員限評價一次、留言一次，送出後不能修改。
- 托育人員只能透過 `get_provider_stats()` 看到自己的彙總統計，看不到個別家長的評價。
- 管理員可讀取所有資料，但帳號、對應關係與最新消息的新增修改，目前都在 Supabase Dashboard 進行。

---

## 資料夾結構

```
├── supabase/
│   ├── config.toml            # 本機開發設定（只影響本機，不套用到雲端專案）
│   ├── migrations/
│   │   └── 20240101_init.sql  # 完整 Schema、RLS 政策、View 與 RPC 函式
│   └── seed.sql               # 本機測試用假資料與測試帳號
├── CHANGELOG.md
└── LICENSE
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

**4. 設定前端**

在前端 repository 的 `js/config.js` 填入 Supabase 專案的 URL 與 anon key，再部署到 GitHub Pages。詳細步驟見[前端 README 的「部署」](https://github.com/baby29760376/baby29760376.github.io#部署)。

**5. 建立使用者**

透過 Supabase Dashboard > Authentication > Users 手動建立管理員、托育人員、家長帳號，並在對應資料表新增資料。

---

## 部署安全檢查清單

`supabase/migrations/20240101_init.sql` 只設定資料庫端的權限（RLS、欄位權限、函式權限）。下列項目不在 migration 裡，必須在 Supabase Dashboard 手動設定。**正式上線前請逐項確認。**

> 本機開發用的 `supabase/config.toml` 只影響本機環境，不會套用到雲端專案。

| # | 項目 | 位置 | 說明 |
|---|------|------|------|
| 1 | 關閉自行註冊 | Authentication 的註冊設定（「允許新使用者註冊」） | 本系統的帳號都由管理者建立。不關閉的話，任何拿到公開 anon key 的人都能自行註冊帳號。介面名稱可能因 Dashboard 版本不同。 |
| 2 | 限制網站網址 | Authentication > URL Configuration | **Site URL** 與 **Redirect URLs** 只填自己的前端網域，不要留 `localhost` 或萬用字元。 |
| 3 | 密碼規則 | Authentication 的密碼設定 | 最小長度設為至少 8。前端改密碼頁雖然也檢查 8 碼，但前端檢查可以被繞過，伺服器端一定要設。 |
| 4 | 洩漏密碼檢查 | 同上 | 可以擋掉已出現在外洩資料庫的密碼。**僅 Pro 方案以上提供**，免費方案無法啟用。 |
| 5 | 速率限制 | Authentication > Rate Limits | 確認登入、註冊、token 更新的限制符合預期，可依實際使用人數調低。 |
| 6 | 保護 Supabase 帳號本身 | Supabase 帳號設定 | 能登入 Dashboard 的人，可以讀寫所有資料。擁有 Dashboard 權限的帳號請開啟 MFA。 |
| 7 | 不放入 service_role key | — | 前端與 repository 只能出現 anon key。`service_role` key 能略過所有權限，絕對不可提交或放進前端。 |
| 8 | 部署後跑 Security Advisor | Dashboard > Advisors > Security Advisor | 部署完成、建立使用者後執行一次，確認沒有 ERROR 等級的項目。 |

### 關於 MFA

Supabase Auth 的 TOTP MFA API 預設是開啟的，但**本專案的前端沒有實作登入時的 MFA 驗證**。因此目前無法強制管理員、托育人員或家長使用 MFA，Dashboard 的設定也不會自動讓登入流程多一道驗證。需要的話，要自行擴充前端（參考 Supabase 的 MFA 文件）。

### 新增函式時要自行收回權限

PostgreSQL 預設會把新函式的執行權開給 `PUBLIC`（包含未登入的 `anon`），migration 裡的 `ALTER DEFAULT PRIVILEGES` 收不掉這一點。之後新增任何函式，請在建立後立刻收回：

```sql
REVOKE EXECUTE ON FUNCTION public.你的函式名稱() FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.你的函式名稱() TO authenticated;
```

### 部署後驗證（未登入）

用公開的 anon key 確認未登入的人讀不到資料。請把 `URL`、`KEY` 換成你自己的專案：

```bash
URL=https://your-project.supabase.co
KEY=your-anon-key

# 這些資料表與統計 View 依設計不開放給未登入者，預期 HTTP 401（不應是 200 並回傳資料）
for t in admins parents child_care_providers parent_provider_assignments \
         evaluations parent_comments provider_evaluation_stats; do
  printf '%s: ' "$t"
  curl -s -o /dev/null -w '%{http_code}\n' "$URL/rest/v1/$t?select=*" \
    -H "apikey: $KEY" -H "Authorization: Bearer $KEY"
done

# 公告是唯一開放給未登入者的資料，預期 HTTP 200
printf 'news: '
curl -s -o /dev/null -w '%{http_code}\n' "$URL/rest/v1/news?select=id" \
  -H "apikey: $KEY" -H "Authorization: Bearer $KEY"

# 自行註冊應被拒絕，預期 HTTP 4xx（回 200 代表註冊沒有關閉）
# 注意：若註冊沒有關閉，這行會真的建立一個帳號，請事後到 Dashboard 刪除
printf 'signup: '
curl -s -o /dev/null -w '%{http_code}\n' -X POST "$URL/auth/v1/signup" \
  -H "apikey: $KEY" -H 'Content-Type: application/json' \
  -d '{"email":"check@example.com","password":"CheckOnly123"}'
```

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

依[前端 README 的「本機開發」](https://github.com/baby29760376/baby29760376.github.io#本機開發)建立 `js/config.local.js`（填入上面 `npx supabase status` 顯示的 API URL 與 anon key），再啟動靜態伺服器：

```bash
cd baby29760376.github.io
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
- **問題回報**：請在本 repository 的 [GitHub Issues](https://github.com/baby29760376/childcare-supabase/issues) 開 issue；涉及資安的問題請勿公開張貼細節，改以 Email 聯絡維護單位。

### 版本與變更紀錄

- 版本號採[語意化版本](https://semver.org/lang/zh-TW/)（`主版號.次版號.修訂號`）。
- 每次發布在 [CHANGELOG.md](CHANGELOG.md) 記錄變更，並在 git 打上對應的 tag（例如 `v1.0.0`）。
- 前端與後端版本號同步。

### 修改資料庫結構

- 目前所有結構都在 `supabase/migrations/20240101_init.sql`。之後的修改請新增一個 migration 檔（`npx supabase migration new <名稱>`），不要直接改已部署過的檔案。
- 新增資料表後，記得開啟 RLS 並加上政策；新增函式後，依上方「新增函式時要自行收回權限」收回 `PUBLIC` 的執行權。
- 修改後在本機執行 `npx supabase db reset`，並用 `npx supabase db advisors --type security` 確認沒有安全性警告。

### 工具更新

- Supabase CLI 以 `npx supabase` 執行，會使用最新版本；若 `config.toml` 因 CLI 改版出現不相容，依 CLI 的錯誤訊息調整（本專案曾因 CLI 3.x 調整過 `[local_smtp]` 與 `[auth.email]`）。
- 雲端的 Supabase 平台由 Supabase 負責更新，請留意 Dashboard 的升級通知與 Security Advisor。

---

## 授權

本專案以 [MIT License](LICENSE) 授權，著作權人為新北市政府青年局。
