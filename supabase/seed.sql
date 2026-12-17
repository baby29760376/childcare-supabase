-- ============================================================
-- seed.sql - 範例假資料（不含真實個資）
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 新北市政府青年局
-- 僅供本地開發測試使用
-- ============================================================
-- 注意：正式環境請勿執行此檔案
-- 真實使用者資料請透過 Supabase Dashboard 手動建立
-- ============================================================
--
-- 本機測試帳號（`npx supabase db reset` 後即可登入）
-- 所有帳號共用密碼：test1234
--
--   Email                    身份       password_changed  對應托育人員
--   admin@example.test       管理員     -                 -
--   provider1@example.test   托育人員   true              -
--   provider2@example.test   托育人員   true              -
--   parent1@example.test     家長       true              provider1
--   parent2@example.test     家長       true              provider1, provider2
--   parent3@example.test     家長       false（首次登入） provider2
--
-- parent3 尚未改過密碼，登入後會被導向「修改密碼」頁，可用來測試首次登入流程。
-- ============================================================

-- ── 測試使用者（auth.users + auth.identities）──────────────────
-- GoTrue 會把下列 token 欄位讀成非 NULL 字串，設為 NULL 會導致登入回 500，
-- 因此一律填入空字串。
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
  created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new,
  email_change, email_change_token_current, phone_change,
  phone_change_token, reauthentication_token
)
SELECT
  '00000000-0000-0000-0000-000000000000', u.id, 'authenticated', 'authenticated',
  u.email, extensions.crypt('test1234', extensions.gen_salt('bf')),
  now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb,
  now(), now(),
  '', '', '', '', '', '', '', ''
FROM (VALUES
  ('a0000000-0000-4000-8000-000000000001'::uuid, 'admin@example.test'),
  ('a0000000-0000-4000-8000-000000000011'::uuid, 'provider1@example.test'),
  ('a0000000-0000-4000-8000-000000000012'::uuid, 'provider2@example.test'),
  ('a0000000-0000-4000-8000-000000000021'::uuid, 'parent1@example.test'),
  ('a0000000-0000-4000-8000-000000000022'::uuid, 'parent2@example.test'),
  ('a0000000-0000-4000-8000-000000000023'::uuid, 'parent3@example.test')
) AS u(id, email);

INSERT INTO auth.identities (
  id, provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at
)
SELECT
  gen_random_uuid(), u.id::text, u.id,
  jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
  'email', now(), now(), now()
FROM auth.users u
WHERE u.email LIKE '%@example.test';

-- ── 角色資料 ─────────────────────────────────────────────────
INSERT INTO public.admins (user_id, name, email)
VALUES ('a0000000-0000-4000-8000-000000000001', '測試管理員', 'admin@example.test');

INSERT INTO public.child_care_providers
  (id, user_id, account, name, gender, introduction, phone, email, password_changed)
VALUES
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000011',
   'provider1', '測試托育人員一', '女', '這是測試用的自我介紹。', '0900-000-001', 'provider1@example.test', true),
  ('b0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000012',
   'provider2', '測試托育人員二', '女', '這是測試用的自我介紹。', '0900-000-002', 'provider2@example.test', true);

INSERT INTO public.parents (user_id, name, email, phone, password_changed)
VALUES
  ('a0000000-0000-4000-8000-000000000021', '測試家長一', 'parent1@example.test', '0911-000-001', true),
  ('a0000000-0000-4000-8000-000000000022', '測試家長二', 'parent2@example.test', '0911-000-002', true),
  ('a0000000-0000-4000-8000-000000000023', '測試家長三', 'parent3@example.test', '0911-000-003', false);

INSERT INTO public.parent_provider_assignments (parent_user_id, provider_id)
VALUES
  ('a0000000-0000-4000-8000-000000000021', 'b0000000-0000-4000-8000-000000000001'),
  ('a0000000-0000-4000-8000-000000000022', 'b0000000-0000-4000-8000-000000000001'),
  ('a0000000-0000-4000-8000-000000000022', 'b0000000-0000-4000-8000-000000000002'),
  ('a0000000-0000-4000-8000-000000000023', 'b0000000-0000-4000-8000-000000000002');

-- 範例最新消息
INSERT INTO public.news (title, content, category, published_date)
VALUES
  ('系統公告', '歡迎使用數位評價回饋機制。', '公告', CURRENT_DATE),
  ('評價說明', '家長可透過本系統對托育人員進行評價，每位托育人員每位家長限評一次。', '說明', CURRENT_DATE);
