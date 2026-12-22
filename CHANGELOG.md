# 變更紀錄

本檔記錄每個版本的重要變更，格式參考 [Keep a Changelog](https://keepachangelog.com/zh-TW/1.1.0/)，版本號採[語意化版本](https://semver.org/lang/zh-TW/)。前端（[baby29760376.github.io](https://github.com/baby29760376/baby29760376.github.io)）與後端版本號同步。

## [1.0.0] - 2026-12-17

公共程式平臺上架版本。以試辦版為基礎，完成資安檢視與公開版整理。

### 新增
- `LICENSE`（MIT），各原始碼檔加上授權與著作權聲明。
- `CHANGELOG.md` 與版本號。
- README 補充專案說明、權限設計、部署安全檢查清單、維護資訊與資料庫結構修改方式。
- `get_provider_stats()`：評價統計改由 RPC 提供，管理員看全部、托育人員只看自己。
- `is_admin()`：供 RLS 政策判斷管理員。
- 本機開發環境：`seed.sql` 內建管理員、托育人員、家長測試帳號。

### 變更
- 系統名稱統一為「數位評價回饋機制」。
- 收回未登入者（`anon`）對所有資料表、序列、函式的權限，只保留讀取 `news`。
- 托育人員與家長只能更新自己資料的 `password_changed` 欄位。
- 評價與留言須先完成首次登入改密碼才能送出。
- 三張身分資料表的 `user_id` 加上唯一限制；RLS 政策改用 `(SELECT auth.uid())`。
- `config.toml` 調整以相容 Supabase CLI 3.x。

### 修正
- 統計用的 View 未受 RLS 限制，未登入也能讀取托育人員姓名、評價統計與家長對應關係。

### 移除
- 前端未使用的 `parent_provider_assignments_view`。

## 試辦版 - 2026-10

新北市三重區居家托育服務中心「托育人員鼓勵機制試辦計畫」使用的版本，試辦期間至 2026-10-31。未另行編號。
