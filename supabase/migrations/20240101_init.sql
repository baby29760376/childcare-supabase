-- ============================================================
-- 數位評價回饋機制 - Supabase Schema
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 新北市政府青年局
-- ============================================================
-- 部署說明：
-- 1. 在 Supabase Dashboard > SQL Editor 執行此檔案
-- 2. 或使用 Supabase CLI：supabase db push
-- ============================================================


-- ── 擴充套件 ─────────────────────────────────────────────────
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";


-- ── 資料表 ───────────────────────────────────────────────────

-- 管理員
CREATE TABLE IF NOT EXISTS public.admins (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     uuid NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  name        text NOT NULL,
  email       text NOT NULL,
  created_at  timestamptz NOT NULL DEFAULT timezone('utc', now())
);

-- 托育人員
CREATE TABLE IF NOT EXISTS public.child_care_providers (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id          uuid NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  account          text NOT NULL,
  name             text NOT NULL,
  gender           text,
  introduction     text,
  phone            text,
  email            text,
  password_changed boolean NOT NULL DEFAULT false,
  created_at       timestamptz NOT NULL DEFAULT timezone('utc', now()),
  updated_at       timestamptz NOT NULL DEFAULT timezone('utc', now())
);

-- 家長
CREATE TABLE IF NOT EXISTS public.parents (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id          uuid NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  name             text NOT NULL,
  email            text NOT NULL,
  phone            text,
  password_changed boolean NOT NULL DEFAULT false,
  created_at       timestamptz NOT NULL DEFAULT timezone('utc', now())
);

-- 家長與托育人員的對應關係
CREATE TABLE IF NOT EXISTS public.parent_provider_assignments (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_user_id  uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  provider_id     uuid NOT NULL REFERENCES public.child_care_providers(id) ON DELETE CASCADE,
  created_at      timestamptz NOT NULL DEFAULT timezone('utc', now())
);

-- 評價（每位家長對每位托育人員只能評價一次）
CREATE TABLE IF NOT EXISTS public.evaluations (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_user_id  uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  provider_id     uuid NOT NULL REFERENCES public.child_care_providers(id) ON DELETE CASCADE,
  -- 一、保親溝通
  communication_1 boolean DEFAULT false,
  communication_2 boolean DEFAULT false,
  communication_3 boolean DEFAULT false,
  communication_4 boolean DEFAULT false,
  communication_5 boolean DEFAULT false,
  -- 二、托育活動安排
  activity_1      boolean DEFAULT false,
  activity_2      boolean DEFAULT false,
  activity_3      boolean DEFAULT false,
  activity_4      boolean DEFAULT false,
  activity_5      boolean DEFAULT false,
  -- 三、作息安排與生活習慣
  routine_1       boolean DEFAULT false,
  routine_2       boolean DEFAULT false,
  routine_3       boolean DEFAULT false,
  routine_4       boolean DEFAULT false,
  routine_5       boolean DEFAULT false,
  -- 四、保親關係
  relationship_1  boolean DEFAULT false,
  relationship_2  boolean DEFAULT false,
  relationship_3  boolean DEFAULT false,
  relationship_4  boolean DEFAULT false,
  relationship_5  boolean DEFAULT false,
  created_at      timestamptz NOT NULL DEFAULT timezone('utc', now()),
  updated_at      timestamptz NOT NULL DEFAULT timezone('utc', now()),
  -- 每位家長對每位托育人員只能評價一次
  UNIQUE (parent_user_id, provider_id)
);

-- 家長留言（每位家長對每位托育人員只能留言一次）
CREATE TABLE IF NOT EXISTS public.parent_comments (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_user_id  uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  provider_id     uuid NOT NULL REFERENCES public.child_care_providers(id) ON DELETE CASCADE,
  comment         text NOT NULL,
  created_at      timestamptz NOT NULL DEFAULT timezone('utc', now()),
  updated_at      timestamptz NOT NULL DEFAULT timezone('utc', now()),
  -- 每位家長對每位托育人員只能留言一次
  UNIQUE (parent_user_id, provider_id)
);

-- 最新消息
CREATE TABLE IF NOT EXISTS public.news (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title          text NOT NULL,
  content        text NOT NULL,
  content_html   text,
  image_url      text,
  category       text NOT NULL,
  published_date date NOT NULL DEFAULT CURRENT_DATE,
  created_at     timestamptz NOT NULL DEFAULT timezone('utc', now())
);


-- ── Views ────────────────────────────────────────────────────

-- 托育人員評價統計（聚合資料，不含個別家長資訊）
-- security_invoker：以查詢者權限執行、套用 RLS；且不開放 anon / authenticated 直接查詢，
-- 前端一律透過下方 public.get_provider_stats() 取得（管理員看全部、托育人員只看自己）
CREATE OR REPLACE VIEW public.provider_evaluation_stats
WITH (security_invoker = true) AS
SELECT
  cp.id   AS provider_id,
  cp.name AS provider_name,
  COALESCE(SUM(
    (CASE WHEN e.communication_1 THEN 1 ELSE 0 END) +
    (CASE WHEN e.communication_2 THEN 1 ELSE 0 END) +
    (CASE WHEN e.communication_3 THEN 1 ELSE 0 END) +
    (CASE WHEN e.communication_4 THEN 1 ELSE 0 END) +
    (CASE WHEN e.communication_5 THEN 1 ELSE 0 END) +
    (CASE WHEN e.activity_1      THEN 1 ELSE 0 END) +
    (CASE WHEN e.activity_2      THEN 1 ELSE 0 END) +
    (CASE WHEN e.activity_3      THEN 1 ELSE 0 END) +
    (CASE WHEN e.activity_4      THEN 1 ELSE 0 END) +
    (CASE WHEN e.activity_5      THEN 1 ELSE 0 END) +
    (CASE WHEN e.routine_1       THEN 1 ELSE 0 END) +
    (CASE WHEN e.routine_2       THEN 1 ELSE 0 END) +
    (CASE WHEN e.routine_3       THEN 1 ELSE 0 END) +
    (CASE WHEN e.routine_4       THEN 1 ELSE 0 END) +
    (CASE WHEN e.routine_5       THEN 1 ELSE 0 END) +
    (CASE WHEN e.relationship_1  THEN 1 ELSE 0 END) +
    (CASE WHEN e.relationship_2  THEN 1 ELSE 0 END) +
    (CASE WHEN e.relationship_3  THEN 1 ELSE 0 END) +
    (CASE WHEN e.relationship_4  THEN 1 ELSE 0 END) +
    (CASE WHEN e.relationship_5  THEN 1 ELSE 0 END)
  ), 0) AS total_hearts,
  COUNT(DISTINCT e.parent_user_id) AS total_parents,
  COALESCE(SUM(
    (CASE WHEN e.communication_1 THEN 1 ELSE 0 END) +
    (CASE WHEN e.communication_2 THEN 1 ELSE 0 END) +
    (CASE WHEN e.communication_3 THEN 1 ELSE 0 END) +
    (CASE WHEN e.communication_4 THEN 1 ELSE 0 END) +
    (CASE WHEN e.communication_5 THEN 1 ELSE 0 END)
  ), 0) AS communication_hearts,
  COALESCE(SUM(
    (CASE WHEN e.activity_1 THEN 1 ELSE 0 END) +
    (CASE WHEN e.activity_2 THEN 1 ELSE 0 END) +
    (CASE WHEN e.activity_3 THEN 1 ELSE 0 END) +
    (CASE WHEN e.activity_4 THEN 1 ELSE 0 END) +
    (CASE WHEN e.activity_5 THEN 1 ELSE 0 END)
  ), 0) AS activity_hearts,
  COALESCE(SUM(
    (CASE WHEN e.routine_1 THEN 1 ELSE 0 END) +
    (CASE WHEN e.routine_2 THEN 1 ELSE 0 END) +
    (CASE WHEN e.routine_3 THEN 1 ELSE 0 END) +
    (CASE WHEN e.routine_4 THEN 1 ELSE 0 END) +
    (CASE WHEN e.routine_5 THEN 1 ELSE 0 END)
  ), 0) AS routine_hearts,
  COALESCE(SUM(
    (CASE WHEN e.relationship_1 THEN 1 ELSE 0 END) +
    (CASE WHEN e.relationship_2 THEN 1 ELSE 0 END) +
    (CASE WHEN e.relationship_3 THEN 1 ELSE 0 END) +
    (CASE WHEN e.relationship_4 THEN 1 ELSE 0 END) +
    (CASE WHEN e.relationship_5 THEN 1 ELSE 0 END)
  ), 0) AS relationship_hearts
FROM public.child_care_providers cp
LEFT JOIN public.evaluations e ON cp.id = e.provider_id
GROUP BY cp.id, cp.name;

REVOKE ALL ON public.provider_evaluation_stats FROM anon, authenticated;


-- ── Functions ────────────────────────────────────────────────

-- 目前使用者是否為管理員（供 RLS policy 使用）
-- SECURITY DEFINER：略過 admins 的 RLS，避免每條 policy 重複子查詢
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.admins WHERE user_id = (SELECT auth.uid())
  );
$$;

REVOKE EXECUTE ON FUNCTION public.is_admin() FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.is_admin() TO authenticated;

-- 托育人員評價統計：管理員可看全部，托育人員只能看自己；家長與未登入者取得空結果
-- 前端呼叫：GET /rest/v1/rpc/get_provider_stats（可加 ?provider_id=eq.<id> 篩選）
CREATE OR REPLACE FUNCTION public.get_provider_stats()
RETURNS SETOF public.provider_evaluation_stats
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT s.*
  FROM public.provider_evaluation_stats s
  WHERE public.is_admin()
     OR s.provider_id IN (
       SELECT cp.id FROM public.child_care_providers cp
       WHERE cp.user_id = (SELECT auth.uid())
     );
$$;

REVOKE EXECUTE ON FUNCTION public.get_provider_stats() FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.get_provider_stats() TO authenticated;


-- ── Row Level Security ───────────────────────────────────────

ALTER TABLE public.admins                    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.child_care_providers      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parents                   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parent_provider_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.evaluations               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parent_comments           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.news                      ENABLE ROW LEVEL SECURITY;

-- 註：policy 中一律寫 (SELECT auth.uid())，讓 Postgres 每次查詢只計算一次


-- admins
CREATE POLICY admins_select_own
  ON public.admins FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()));

-- child_care_providers
CREATE POLICY providers_select_own
  ON public.child_care_providers FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()));

CREATE POLICY parents_select_assigned_providers
  ON public.child_care_providers FOR SELECT TO authenticated
  USING (
    EXISTS (SELECT 1 FROM public.parents WHERE parents.user_id = (SELECT auth.uid()))
    AND id IN (
      SELECT provider_id FROM public.parent_provider_assignments
      WHERE parent_user_id = (SELECT auth.uid())
    )
  );

CREATE POLICY admins_select_all_providers
  ON public.child_care_providers FOR SELECT TO authenticated
  USING ((SELECT public.is_admin()));

-- 托育人員只能更新自己的資料列；可更新的欄位由下方欄位權限限制為 password_changed
CREATE POLICY providers_update_password_changed
  ON public.child_care_providers FOR UPDATE TO authenticated
  USING (user_id = (SELECT auth.uid()))
  WITH CHECK (user_id = (SELECT auth.uid()));

-- parents
CREATE POLICY parents_select_own
  ON public.parents FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()));

CREATE POLICY admins_select_all_parents
  ON public.parents FOR SELECT TO authenticated
  USING ((SELECT public.is_admin()));

-- 家長只能更新自己的資料列；可更新的欄位由下方欄位權限限制為 password_changed
CREATE POLICY parents_update_password_changed
  ON public.parents FOR UPDATE TO authenticated
  USING (user_id = (SELECT auth.uid()))
  WITH CHECK (user_id = (SELECT auth.uid()));

-- parent_provider_assignments
CREATE POLICY parents_select_own_assignments
  ON public.parent_provider_assignments FOR SELECT TO authenticated
  USING (parent_user_id = (SELECT auth.uid()));

CREATE POLICY admins_select_all_assignments
  ON public.parent_provider_assignments FOR SELECT TO authenticated
  USING ((SELECT public.is_admin()));

-- evaluations
CREATE POLICY parents_select_own_evaluations
  ON public.evaluations FOR SELECT TO authenticated
  USING (parent_user_id = (SELECT auth.uid()));

CREATE POLICY admins_select_all_evaluations
  ON public.evaluations FOR SELECT TO authenticated
  USING ((SELECT public.is_admin()));

-- 家長須已變更過初始密碼，且只能評價被分配的托育人員
CREATE POLICY parents_insert_evaluation_once
  ON public.evaluations FOR INSERT TO authenticated
  WITH CHECK (
    parent_user_id = (SELECT auth.uid())
    AND EXISTS (
      SELECT 1 FROM public.parents p
      WHERE p.user_id = (SELECT auth.uid())
      AND p.password_changed
    )
    AND EXISTS (
      SELECT 1 FROM public.parent_provider_assignments ppa
      WHERE ppa.parent_user_id = (SELECT auth.uid())
      AND ppa.provider_id = evaluations.provider_id
    )
  );

-- parent_comments
CREATE POLICY parents_select_own_comments
  ON public.parent_comments FOR SELECT TO authenticated
  USING (parent_user_id = (SELECT auth.uid()));

CREATE POLICY admins_select_all_comments
  ON public.parent_comments FOR SELECT TO authenticated
  USING ((SELECT public.is_admin()));

-- 家長須已變更過初始密碼，且只能留言給被分配的托育人員
CREATE POLICY parents_insert_comment_once
  ON public.parent_comments FOR INSERT TO authenticated
  WITH CHECK (
    parent_user_id = (SELECT auth.uid())
    AND EXISTS (
      SELECT 1 FROM public.parents p
      WHERE p.user_id = (SELECT auth.uid())
      AND p.password_changed
    )
    AND EXISTS (
      SELECT 1 FROM public.parent_provider_assignments ppa
      WHERE ppa.parent_user_id = (SELECT auth.uid())
      AND ppa.provider_id = parent_comments.provider_id
    )
  );

-- news（公開）
CREATE POLICY anyone_select_news
  ON public.news FOR SELECT TO public
  USING (true);


-- ── 權限（GRANT / REVOKE）────────────────────────────────────
-- 放在檔案最後，確保套用到上方建立的所有物件

-- 欄位權限：托育人員 / 家長只能更新 password_changed，不能改姓名、Email 等其他欄位
--
-- 已知限制：password_changed 必須開放本人更新，前端改密碼流程才能標記完成。
-- 因此使用者可以直接呼叫 API 把自己的 password_changed 設為 true，略過
-- 「首次登入須改密碼」。影響僅限使用者自己（跳過自己的改密碼步驟），
-- 不會取得額外權限：RLS 限定只能更新自己的資料列，欄位權限限定只能改這一欄。
-- 若要完全由伺服器端強制，可改為由 trigger 或 SECURITY DEFINER 函式在
-- 密碼實際變更時設定此欄，並收回此欄的 UPDATE 權限。
REVOKE UPDATE ON public.child_care_providers FROM authenticated;
REVOKE UPDATE ON public.parents              FROM authenticated;
GRANT  UPDATE (password_changed) ON public.child_care_providers TO authenticated;
GRANT  UPDATE (password_changed) ON public.parents              TO authenticated;

-- 未登入（anon）只能讀取最新消息
REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM anon;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM anon;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM anon;
GRANT SELECT ON public.news TO anon;

-- 之後新建的資料表 / 序列 / 函式也不自動開放給 anon
-- 註：函式預設仍會授權 EXECUTE 給 PUBLIC（含 anon），新增函式時請自行 REVOKE ... FROM public
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES    FROM anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM anon;
