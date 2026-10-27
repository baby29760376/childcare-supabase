-- ============================================================
-- 托育人員鼓勵機制試辦計畫 - Supabase Schema
-- 新北市三重區居家托育服務中心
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
  user_id     uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name        text NOT NULL,
  email       text NOT NULL,
  created_at  timestamptz NOT NULL DEFAULT timezone('utc', now())
);

-- 托育人員
CREATE TABLE IF NOT EXISTS public.child_care_providers (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id          uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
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
  user_id          uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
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
CREATE OR REPLACE VIEW public.provider_evaluation_stats AS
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

-- 家長托育人員對應關係 View
CREATE OR REPLACE VIEW public.parent_provider_assignments_view AS
SELECT id, parent_user_id, provider_id, created_at
FROM public.parent_provider_assignments;


-- ── Row Level Security ───────────────────────────────────────

ALTER TABLE public.admins                    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.child_care_providers      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parents                   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parent_provider_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.evaluations               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parent_comments           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.news                      ENABLE ROW LEVEL SECURITY;


-- admins
CREATE POLICY admins_select_own
  ON public.admins FOR SELECT TO authenticated
  USING (auth.uid() = user_id);

-- child_care_providers
CREATE POLICY providers_select_own
  ON public.child_care_providers FOR SELECT TO authenticated
  USING (user_id = auth.uid());

CREATE POLICY parents_select_assigned_providers
  ON public.child_care_providers FOR SELECT TO authenticated
  USING (
    EXISTS (SELECT 1 FROM public.parents WHERE parents.user_id = auth.uid())
    AND id IN (
      SELECT provider_id FROM public.parent_provider_assignments
      WHERE parent_user_id = auth.uid()
    )
  );

CREATE POLICY admins_select_all_providers
  ON public.child_care_providers FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.admins WHERE admins.user_id = auth.uid()));

CREATE POLICY providers_update_password_changed
  ON public.child_care_providers FOR UPDATE TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- parents
CREATE POLICY parents_select_own
  ON public.parents FOR SELECT TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY admins_select_all_parents
  ON public.parents FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.admins WHERE admins.user_id = auth.uid()));

CREATE POLICY parents_update_password_changed
  ON public.parents FOR UPDATE TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- parent_provider_assignments
CREATE POLICY parents_select_own_assignments
  ON public.parent_provider_assignments FOR SELECT TO authenticated
  USING (parent_user_id = auth.uid());

CREATE POLICY admins_select_all_assignments
  ON public.parent_provider_assignments FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.admins WHERE admins.user_id = auth.uid()));

-- evaluations
CREATE POLICY parents_select_own_evaluations
  ON public.evaluations FOR SELECT TO authenticated
  USING (auth.uid() = parent_user_id);

CREATE POLICY admins_select_all_evaluations
  ON public.evaluations FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.admins WHERE admins.user_id = auth.uid()));

CREATE POLICY parents_insert_evaluation_once
  ON public.evaluations FOR INSERT TO authenticated
  WITH CHECK (
    parent_user_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.parent_provider_assignments ppa
      WHERE ppa.parent_user_id = auth.uid()
      AND ppa.provider_id = evaluations.provider_id
    )
  );

-- parent_comments
CREATE POLICY parents_select_own_comments
  ON public.parent_comments FOR SELECT TO authenticated
  USING (parent_user_id = auth.uid());

CREATE POLICY admins_select_all_comments
  ON public.parent_comments FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.admins WHERE admins.user_id = auth.uid()));

CREATE POLICY parents_insert_comment_once
  ON public.parent_comments FOR INSERT TO authenticated
  WITH CHECK (
    parent_user_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.parent_provider_assignments ppa
      WHERE ppa.parent_user_id = auth.uid()
      AND ppa.provider_id = parent_comments.provider_id
    )
  );

-- news（公開）
CREATE POLICY anyone_select_news
  ON public.news FOR SELECT TO public
  USING (true);
