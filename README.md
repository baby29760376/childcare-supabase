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
| `provider_evaluation_stats` | 托育人員評價統計（聚合資料，不含個別家長資訊） |
| `parent_provider_assignments_view` | 家長托育人員對應關係 |

---

## 注意事項

- `seed.sql` 僅含範例假資料，**不含任何真實個資**
- 真實使用者資料請透過 Supabase Dashboard 手動建立
- Supabase API Key 請勿提交至 repository
