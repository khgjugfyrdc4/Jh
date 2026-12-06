-- ============================================================================
--  نورتاز 1.9.2 — فایل «کامل و یک‌تکه» دیتابیس Supabase
--
--  روش اجرا:  Supabase → SQL Editor → New query → کل این فایل را Paste کن → Run
--
--  ✔ روی پروژهٔ کاملاً خالی کار می‌کند (همهٔ جدول‌ها و توابع را می‌سازد و مقداردهی می‌کند)
--  ✔ روی نصب قبلی هم کار می‌کند (۱.۷.x تا ۱.۸.۸) — هیچ داده‌ای پاک نمی‌شود
--  ✔ اجرای دوباره بی‌خطر است
--  ✔ در پایان یک ردیف «✅ موفقیت» با تعداد جدول‌ها و توابع نشان می‌دهد
--
--  دیگر لازم نیست چند فایل را پشت‌سرهم اجرا کنی؛ فقط همین یک فایل.
--  (ساخته‌شده از sql/000-base.sql + sql/100-patches.sql + sql/189-fixes.sql + sql/190-plus.sql)
-- ============================================================================

-- نقش‌های سوپابیس (روی Supabase از قبل هستند؛ روی PostgreSQL خام ساخته می‌شوند)
DO $$ BEGIN CREATE ROLE anon NOLOGIN; EXCEPTION WHEN duplicate_object THEN NULL; WHEN insufficient_privilege THEN NULL; END $$;
DO $$ BEGIN CREATE ROLE authenticated NOLOGIN; EXCEPTION WHEN duplicate_object THEN NULL; WHEN insufficient_privilege THEN NULL; END $$;
DO $$ BEGIN CREATE ROLE service_role NOLOGIN; EXCEPTION WHEN duplicate_object THEN NULL; WHEN insufficient_privilege THEN NULL; END $$;

-- ★ پاک‌سازی نسخه‌های تکراری توابع (overload)
--   اگر از فایل‌های قدیمی یک تابع با پارامترهای متفاوت مانده باشد، PostgREST نمی‌تواند انتخاب کند
--   (خطای PGRST203) و بازی بی‌صدا «آفلاین» می‌شود: سکه ثبت نمی‌شود، خرید انجام نمی‌شود.
--   این‌جا همهٔ نسخه‌های قبلیِ توابع این فایل حذف و پایین‌تر دقیقاً یک نسخه از هرکدام ساخته می‌شود.
CREATE OR REPLACE FUNCTION public._nt_drop_overloads(p_names TEXT[])
RETURNS VOID LANGUAGE plpgsql AS $fn$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT p.oid::regprocedure::text AS sig
    FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.prokind = 'f' AND p.proname = ANY(p_names)
  LOOP
    BEGIN
      EXECUTE 'DROP FUNCTION ' || r.sig;
    EXCEPTION WHEN OTHERS THEN NULL;   -- اگر چیزی به آن وابسته بود، دست نمی‌خورد
    END;
  END LOOP;
END;
$fn$;

DO $$ BEGIN PERFORM public._nt_drop_overloads(ARRAY[
    '_nt_ball_buyable', '_nt_bump_stamp', '_nt_bump_wallet', '_nt_coin_catalog', '_nt_coin_price', '_nt_daily_deal_skin',
    '_nt_economy', '_nt_gameplay', '_nt_hash_password', '_nt_level', '_nt_live', '_nt_name_error',
    '_nt_next_week_iso', '_nt_password_error', '_nt_password_ok', '_nt_player_admin_edit', '_nt_player_json', '_nt_player_welcome',
    '_nt_players_guard', '_nt_sha256', '_nt_shop_economy', '_nt_shop_item_on', '_nt_shop_price', '_nt_skin_price',
    '_nt_username_error', '_nt_week_key', 'nt_admin_reset_password', 'nt_admin_set_wallet', 'nt_ball_prices_json', 'nt_bootstrap',
    'nt_box_keys_fix', 'nt_box_open', 'nt_box_open_paid', 'nt_box_stats', 'nt_boxes_json', 'nt_buy_key',
    'nt_buy_magnet_coins', 'nt_buy_power_coins', 'nt_buy_shield_coins', 'nt_check_username', 'nt_claim_message', 'nt_claim_reward',
    'nt_error_logs', 'nt_get_live', 'nt_leaderboard', 'nt_live_version', 'nt_login', 'nt_me',
    'nt_messages', 'nt_patch_me', 'nt_register', 'nt_register_password', 'nt_report_error', 'nt_revive',
    'nt_run_finish', 'nt_run_start', 'nt_send_feedback', 'nt_send_voice', 'nt_set_ball_price', 'nt_set_ball_prices',
    'nt_set_box_pay', 'nt_set_bundle', 'nt_set_coin_earning', 'nt_set_coin_rates', 'nt_set_live', 'nt_set_password',
    'nt_set_shop_price', 'nt_set_store', 'nt_set_store_section', 'nt_shop_buy', 'nt_shop_prices_json', 'nt_store_json',
    'nt_store_order', 'nt_store_verify', 'nt_sync_wallet', 'nt_voice_get', 'nt_voice_list'
]); END $$;

-- ============================================================================
-- نورتاز (Noortaz) v1.7.1 — اسکریپت راه‌اندازی دیتابیس امن روی Supabase (رایگان)
-- ============================================================================
-- راهنما (فقط ۱ بار):
-- 1. در سایت https://supabase.com (یا Supabase یک‌کلیکی روی https://liara.ir) یک پروژه بساز.
-- 2. از منوی چپ وارد «SQL Editor» شو و «New query» را بزن.
-- 3. کل این فایل را کپی کن و اینجا پیست کن و دکمه «Run» را بزن.
-- 4. از منوی Settings -> API سه مقدار زیر را بردار و در اپلیکیشن «نورتاز سازنده» وارد کن:
--      - Project URL          (https://xxxxx.supabase.co)
--      - anon / public key    (کلید عمومی امن — فقط مجاز به صدا زدن توابع ضدتقلب)
--      - service_role key     (کلید محرمانه مدیر — فقط روی گوشی خودت ذخیره می‌شود!)
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1) جداول اصلی (با پیشوند nt_ برای تمیزی)
CREATE TABLE IF NOT EXISTS public.nt_players (
  id BIGSERIAL PRIMARY KEY,
  uid TEXT NOT NULL UNIQUE,
  username TEXT NOT NULL UNIQUE,
  player_name TEXT NOT NULL,
  avatar_icon TEXT NOT NULL DEFAULT '🚀',
  avatar_image TEXT NOT NULL DEFAULT '',
  token_hash TEXT NOT NULL UNIQUE,
  xp INTEGER NOT NULL DEFAULT 0,
  level INTEGER NOT NULL DEFAULT 1,
  wallet INTEGER NOT NULL DEFAULT 0,
  best_score INTEGER NOT NULL DEFAULT 0,
  weekly_best INTEGER NOT NULL DEFAULT 0,
  weekly_key TEXT NOT NULL DEFAULT '',
  best_meters INTEGER NOT NULL DEFAULT 0,
  best_stage INTEGER NOT NULL DEFAULT 1,
  campaign_stage INTEGER NOT NULL DEFAULT 1,
  total_stars INTEGER NOT NULL DEFAULT 0,
  total_games INTEGER NOT NULL DEFAULT 0,
  total_gems INTEGER NOT NULL DEFAULT 0,
  total_meters INTEGER NOT NULL DEFAULT 0,
  total_near INTEGER NOT NULL DEFAULT 0,
  total_jumps INTEGER NOT NULL DEFAULT 0,
  total_lane_changes INTEGER NOT NULL DEFAULT 0,
  play_seconds INTEGER NOT NULL DEFAULT 0,
  selected_ball TEXT NOT NULL DEFAULT 'shahab',
  owned_balls JSONB NOT NULL DEFAULT '["shahab"]'::jsonb,
  start_shields INTEGER NOT NULL DEFAULT 0,
  magnet_level INTEGER NOT NULL DEFAULT 0,
  quality TEXT NOT NULL DEFAULT 'auto',
  control TEXT NOT NULL DEFAULT 'tap',
  app_version TEXT NOT NULL DEFAULT '1.7.4',
  app_version_code INTEGER NOT NULL DEFAULT 0,
  edition TEXT NOT NULL DEFAULT 'player',
  banned BOOLEAN NOT NULL DEFAULT FALSE,
  ban_reason TEXT NOT NULL DEFAULT '',
  pending_gift_gems INTEGER NOT NULL DEFAULT 0,
  cheat_flags INTEGER NOT NULL DEFAULT 0,
  last_cheat_reason TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  last_seen_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.nt_run_sessions (
  id TEXT PRIMARY KEY,
  player_id BIGINT NOT NULL REFERENCES public.nt_players(id) ON DELETE CASCADE,
  mode TEXT NOT NULL DEFAULT 'endless',
  stage_num INTEGER NOT NULL DEFAULT 1,
  seed INTEGER NOT NULL DEFAULT 0,
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  finished_at TIMESTAMPTZ,
  accepted BOOLEAN NOT NULL DEFAULT FALSE,
  score INTEGER NOT NULL DEFAULT 0,
  meters INTEGER NOT NULL DEFAULT 0,
  gems INTEGER NOT NULL DEFAULT 0,
  near_misses INTEGER NOT NULL DEFAULT 0,
  jumps INTEGER NOT NULL DEFAULT 0,
  lane_changes INTEGER NOT NULL DEFAULT 0,
  boosts INTEGER NOT NULL DEFAULT 0,
  stage_reached INTEGER NOT NULL DEFAULT 1,
  seconds INTEGER NOT NULL DEFAULT 0,
  flag_reason TEXT NOT NULL DEFAULT ''
);

CREATE TABLE IF NOT EXISTS public.nt_messages (
  id TEXT PRIMARY KEY,
  kind TEXT NOT NULL DEFAULT 'broadcast',
  to_username TEXT,
  title TEXT NOT NULL,
  body TEXT NOT NULL DEFAULT '',
  sender TEXT NOT NULL DEFAULT 'REZASHELBI',
  gift_gems INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.nt_message_claims (
  id BIGSERIAL PRIMARY KEY,
  message_id TEXT NOT NULL REFERENCES public.nt_messages(id) ON DELETE CASCADE,
  player_id BIGINT NOT NULL REFERENCES public.nt_players(id) ON DELETE CASCADE,
  claimed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (message_id, player_id)
);

CREATE TABLE IF NOT EXISTS public.nt_feedback (
  id BIGSERIAL PRIMARY KEY,
  player_id BIGINT NOT NULL REFERENCES public.nt_players(id) ON DELETE CASCADE,
  username TEXT NOT NULL,
  player_name TEXT NOT NULL,
  uid TEXT NOT NULL,
  text TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.nt_reward_claims (
  id BIGSERIAL PRIMARY KEY,
  player_id BIGINT NOT NULL REFERENCES public.nt_players(id) ON DELETE CASCADE,
  reward_key TEXT NOT NULL,
  gems INTEGER NOT NULL DEFAULT 0,
  xp INTEGER NOT NULL DEFAULT 0,
  claimed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (player_id, reward_key)
);

CREATE TABLE IF NOT EXISTS public.nt_config (
  id INTEGER PRIMARY KEY DEFAULT 1,
  game_title TEXT NOT NULL DEFAULT 'نورتاز',
  studio TEXT NOT NULL DEFAULT 'REZASHELBI',
  maintenance_mode BOOLEAN NOT NULL DEFAULT FALSE,
  maintenance_text TEXT NOT NULL DEFAULT '',
  welcome_gems_bonus INTEGER NOT NULL DEFAULT 50,
  motd TEXT NOT NULL DEFAULT '',
  min_version TEXT NOT NULL DEFAULT '1.7.1',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.nt_config ADD COLUMN IF NOT EXISTS min_version_code INTEGER NOT NULL DEFAULT 0;
ALTER TABLE public.nt_config ADD COLUMN IF NOT EXISTS force_update_url TEXT NOT NULL DEFAULT '';
ALTER TABLE public.nt_config ADD COLUMN IF NOT EXISTS force_update_text TEXT NOT NULL DEFAULT '';
ALTER TABLE public.nt_config ADD COLUMN IF NOT EXISTS economy_json JSONB NOT NULL DEFAULT '{}'::jsonb;
ALTER TABLE public.nt_config ADD COLUMN IF NOT EXISTS challenges_json JSONB NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.nt_config ADD COLUMN IF NOT EXISTS gameplay_json JSONB NOT NULL DEFAULT '{}'::jsonb;
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS app_version_code INTEGER NOT NULL DEFAULT 0;

INSERT INTO public.nt_config (id) VALUES (1) ON CONFLICT (id) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.nt_releases (
  id BIGSERIAL PRIMARY KEY,
  version_code INTEGER NOT NULL,
  version_name TEXT NOT NULL,
  notes TEXT NOT NULL DEFAULT '',
  required BOOLEAN NOT NULL DEFAULT FALSE,
  file_name TEXT NOT NULL,
  download_url TEXT NOT NULL DEFAULT '',
  size_bytes INTEGER NOT NULL DEFAULT 0,
  sha256 TEXT NOT NULL DEFAULT '',
  active BOOLEAN NOT NULL DEFAULT TRUE,
  published_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.nt_audit_logs (
  id BIGSERIAL PRIMARY KEY,
  kind TEXT NOT NULL,
  actor TEXT NOT NULL,
  detail TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2) قفل کامل امنیتی (RLS): کلید عمومی anon هیچ دسترسی مستقیم خواندن/نوشتن به هیچ جدولی ندارد!
ALTER TABLE public.nt_players ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nt_run_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nt_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nt_message_claims ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nt_feedback ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nt_reward_claims ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nt_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nt_releases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nt_audit_logs ENABLE ROW LEVEL SECURITY;

GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;

REVOKE ALL ON TABLE
  public.nt_players, public.nt_run_sessions, public.nt_messages,
  public.nt_message_claims, public.nt_feedback, public.nt_reward_claims,
  public.nt_config, public.nt_releases, public.nt_audit_logs
FROM PUBLIC, anon, authenticated;

GRANT ALL ON TABLE
  public.nt_players, public.nt_run_sessions, public.nt_messages,
  public.nt_message_claims, public.nt_feedback, public.nt_reward_claims,
  public.nt_config, public.nt_releases, public.nt_audit_logs
TO service_role;

GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO service_role;

-- 3) توابع کمکی داخلی
CREATE OR REPLACE FUNCTION public._nt_sha256(p_text TEXT)
RETURNS TEXT LANGUAGE sql IMMUTABLE SET search_path = public, extensions AS $$
  SELECT encode(digest(convert_to(p_text, 'UTF8'), 'sha256'), 'hex');
$$;

CREATE OR REPLACE FUNCTION public._nt_week_key()
RETURNS TEXT LANGUAGE sql STABLE AS $$
  SELECT to_char(timezone('UTC', NOW()), 'IYYY-"W"IW');
$$;

CREATE OR REPLACE FUNCTION public._nt_next_week_iso()
RETURNS TEXT LANGUAGE sql STABLE AS $$
  SELECT to_char((date_trunc('week', timezone('UTC', NOW())) + INTERVAL '7 days') AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"');
$$;

CREATE OR REPLACE FUNCTION public._nt_level(p_xp INTEGER)
RETURNS INTEGER LANGUAGE sql IMMUTABLE AS $$
  SELECT floor(sqrt(GREATEST(0, p_xp)::double precision / 60.0))::integer + 1;
$$;

CREATE OR REPLACE FUNCTION public._nt_gameplay()
RETURNS JSONB LANGUAGE plpgsql STABLE AS $$
DECLARE
  raw JSONB;
  defaults JSONB := '{"wallSpacing":1.26,"zigzagSpacing":1.28,"speedScale":0.96,"startSpeed":22.5,"maxSpeed":60,"density":0.94,"laneSlack":0.68,"tripleWallChance":0.42,"gemRate":1.0,"pickupRate":1.0,"shieldTime":6,"musicSync":1.0,"stagesEnabled":true,"practiceEnabled":true,"customMusicEnabled":true,"extraPowersEnabled":true,"trailEnabled":true,"shopEnabled":true,"leaderboardEnabled":true,"feedbackEnabled":true}'::jsonb;
BEGIN
  SELECT COALESCE(gameplay_json, '{}'::jsonb) INTO raw FROM public.nt_config WHERE id = 1;
  RETURN defaults || COALESCE(raw, '{}'::jsonb);
END;
$$;

CREATE OR REPLACE FUNCTION public._nt_economy()
RETURNS JSONB LANGUAGE plpgsql STABLE AS $$
DECLARE
  raw JSONB;
  defaults JSONB := '{"shahab":0,"azar":350,"yaghoot":800,"zomorod":1400,"yakh":2200,"godazeh":3200,"kahkeshan":4500,"talaei":6200,"plasma":8500,"siahchale":11000,"ghoghnoos":13500,"cyber":16500,"manshoor":20000}'::jsonb;
  skins JSONB;
  sp INTEGER;
  dp INTEGER;
  mp JSONB;
  wp JSONB;
  ov TEXT;
BEGIN
  SELECT COALESCE(economy_json, '{}'::jsonb) INTO raw FROM public.nt_config WHERE id = 1;
  skins := defaults || COALESCE(raw->'skins', '{}'::jsonb);
  skins := jsonb_set(skins, '{shahab}', '0'::jsonb);
  sp := GREATEST(0, LEAST(100000, COALESCE((raw->>'shieldPrice')::integer, 200)));
  dp := GREATEST(0, LEAST(75, COALESCE((raw->>'dealDiscountPercent')::integer, 25)));
  mp := CASE WHEN jsonb_typeof(raw->'magnetPrices') = 'array' AND jsonb_array_length(raw->'magnetPrices') = 3 THEN raw->'magnetPrices' ELSE '[700,1600,3200]'::jsonb END;
  wp := CASE WHEN jsonb_typeof(raw->'weeklyPrizes') = 'array' AND jsonb_array_length(raw->'weeklyPrizes') = 3 THEN raw->'weeklyPrizes' ELSE '[500,300,150]'::jsonb END;
  ov := COALESCE(raw->>'dealSkinId', '');
  RETURN jsonb_build_object('skins', skins, 'shieldPrice', sp, 'magnetPrices', mp, 'powerPrices', COALESCE(raw->'powerPrices', '{"slowmo":180,"doubleGem":220,"nitro":260,"shockwave":240,"ghost":250}'::jsonb), 'powerUpgradePrices', COALESCE(raw->'powerUpgradePrices', '{"slowmo":[650,1500,3000],"doubleGem":[800,1800,3600],"nitro":[950,2100,4200],"ghost":[900,2000,4000]}'::jsonb), 'dealDiscountPercent', dp, 'dealSkinId', ov, 'weeklyPrizes', wp);
END;
$$;

CREATE OR REPLACE FUNCTION public._nt_daily_deal_skin()
RETURNS TEXT LANGUAGE plpgsql STABLE AS $$
DECLARE
  paid TEXT[] := ARRAY['azar','yaghoot','zomorod','yakh','godazeh','kahkeshan','talaei','plasma','siahchale','ghoghnoos','cyber','manshoor'];
  day_num INTEGER := floor(extract(epoch FROM date_trunc('day', timezone('UTC', NOW()))) / 86400)::integer;
  ov TEXT;
BEGIN
  SELECT COALESCE(economy_json->>'dealSkinId', '') INTO ov FROM public.nt_config WHERE id = 1;
  IF ov <> '' AND ov = ANY(paid) THEN RETURN ov; END IF;
  RETURN paid[(day_num % array_length(paid, 1)) + 1];
END;
$$;

CREATE OR REPLACE FUNCTION public._nt_skin_price(p_id TEXT)
RETURNS INTEGER LANGUAGE plpgsql STABLE AS $$
DECLARE
  econ JSONB := public._nt_economy();
  base INTEGER;
  disc INTEGER := COALESCE((econ->>'dealDiscountPercent')::integer, 25);
BEGIN
  IF NOT (econ->'skins' ? p_id) THEN RETURN NULL; END IF;
  base := GREATEST(0, COALESCE((econ->'skins'->>p_id)::integer, 0));
  IF base = 0 THEN RETURN 0; END IF;
  IF p_id = public._nt_daily_deal_skin() AND disc > 0 THEN
    RETURN floor(base * (100 - disc) / 100.0)::integer;
  END IF;
  RETURN base;
END;
$$;

CREATE OR REPLACE FUNCTION public._nt_player_json(p public.nt_players)
RETURNS JSONB LANGUAGE sql STABLE AS $$
  SELECT jsonb_build_object(
    'uid', p.uid,
    'username', p.username,
    'playerName', p.player_name,
    'avatarIcon', p.avatar_icon,
    'avatarImage', p.avatar_image,
    'level', p.level,
    'xp', p.xp,
    'wallet', p.wallet,
    'best', p.best_score,
    'weeklyBest', CASE WHEN p.weekly_key = public._nt_week_key() THEN p.weekly_best ELSE 0 END,
    'bestMeters', p.best_meters,
    'bestStage', p.best_stage,
    'campaignStage', p.campaign_stage,
    'totalStars', p.total_stars,
    'totalGames', p.total_games,
    'totalGems', p.total_gems,
    'totalDistanceMeters', p.total_meters,
    'totalWallsDodged', p.total_near,
    'totalJumps', p.total_jumps,
    'totalLaneChanges', p.total_lane_changes,
    'playSeconds', p.play_seconds,
    'selectedBall', p.selected_ball,
    'ownedBalls', p.owned_balls,
    'unlockedBallsCount', jsonb_array_length(p.owned_balls),
    'startShields', p.start_shields,
    'magnetLevel', p.magnet_level,
    'quality', p.quality,
    'control', p.control,
    'appVersion', p.app_version,
    'appVersionCode', COALESCE(p.app_version_code, 0),
    'edition', p.edition,
    'banned', p.banned,
    'banReason', p.ban_reason,
    'pendingGiftGems', p.pending_gift_gems,
    'cheatFlags', p.cheat_flags,
    'lastCheatReason', p.last_cheat_reason,
    'createdAt', to_char(p.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
    'lastSeenAt', to_char(p.last_seen_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')
  );
$$;

-- 4) توابع امن بازیکن (SECURITY DEFINER — با احراز هویت توکن و ضدتقلب سمت دیتابیس)

CREATE OR REPLACE FUNCTION public.nt_bootstrap()
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  cfg public.nt_config;
  rel public.nt_releases;
  econ JSONB := public._nt_economy();
  deal_id TEXT := public._nt_daily_deal_skin();
  active_ch JSONB;
BEGIN
  SELECT * INTO cfg FROM public.nt_config WHERE id = 1;
  SELECT * INTO rel FROM public.nt_releases WHERE active = TRUE ORDER BY version_code DESC LIMIT 1;
  SELECT COALESCE(jsonb_agg(elem), '[]'::jsonb) INTO active_ch
  FROM jsonb_array_elements(COALESCE(cfg.challenges_json, '[]'::jsonb)) elem
  WHERE COALESCE((elem->>'active')::boolean, TRUE) = TRUE;

  RETURN jsonb_build_object(
    'config', jsonb_build_object(
      'gameTitle', COALESCE(cfg.game_title, 'نورتاز'),
      'studio', COALESCE(cfg.studio, 'REZASHELBI'),
      'maintenanceMode', COALESCE(cfg.maintenance_mode, FALSE),
      'maintenanceText', COALESCE(cfg.maintenance_text, ''),
      'welcomeGemsBonus', COALESCE(cfg.welcome_gems_bonus, 50),
      'motd', COALESCE(cfg.motd, ''),
      'minVersion', COALESCE(cfg.min_version, '1.7.3'),
      'minVersionCode', COALESCE(cfg.min_version_code, 0),
      'forceUpdateUrl', COALESCE(cfg.force_update_url, ''),
      'forceUpdateText', COALESCE(cfg.force_update_text, '')
    ),
    'economy', econ,
    'gameplay', public._nt_gameplay(),
    'challenges', active_ch,
    'season', jsonb_build_object(
      'weekKey', public._nt_week_key(),
      'resetsAt', public._nt_next_week_iso(),
      'prizes', econ->'weeklyPrizes'
    ),
    'dailyDeal', jsonb_build_object(
      'skinId', deal_id,
      'discountPercent', COALESCE((econ->>'dealDiscountPercent')::integer, 25),
      'price', COALESCE(public._nt_skin_price(deal_id), 0)
    ),
    'release', CASE WHEN rel.id IS NULL THEN NULL ELSE jsonb_build_object(
      'versionCode', rel.version_code,
      'versionName', rel.version_name,
      'notes', rel.notes,
      'required', rel.required,
      'fileName', rel.file_name,
      'downloadUrl', rel.download_url,
      'sizeBytes', rel.size_bytes,
      'sha256', rel.sha256,
      'publishedAt', to_char(rel.published_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')
    ) END,
    'serverTime', to_char(NOW() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_check_username(p_username TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  u TEXT := lower(trim(COALESCE(p_username, '')));
  reserved TEXT[] := ARRAY['admin','creator','rezashelbi','noortaz','support','system','root','moderator','official'];
BEGIN
  IF u !~ '^[a-z][a-z0-9_]{2,19}$' THEN RETURN jsonb_build_object('status', 'invalid'); END IF;
  IF u = ANY(reserved) THEN RETURN jsonb_build_object('status', 'taken'); END IF;
  IF EXISTS (SELECT 1 FROM public.nt_players WHERE username = u) THEN RETURN jsonb_build_object('status', 'taken'); END IF;
  RETURN jsonb_build_object('status', 'free');
END;
$$;

DROP FUNCTION IF EXISTS public.nt_register(TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT);
CREATE OR REPLACE FUNCTION public.nt_register(
  p_username TEXT,
  p_player_name TEXT,
  p_avatar_icon TEXT DEFAULT '🚀',
  p_avatar_image TEXT DEFAULT '',
  p_uid TEXT DEFAULT '',
  p_app_version TEXT DEFAULT '1.7.4',
  p_edition TEXT DEFAULT 'player',
  p_app_version_code INTEGER DEFAULT 0
)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  u TEXT := lower(trim(COALESCE(p_username, '')));
  nm TEXT := left(trim(COALESCE(p_player_name, '')), 16);
  av TEXT := CASE WHEN p_avatar_image LIKE 'data:image/%' AND length(p_avatar_image) <= 260000 THEN p_avatar_image ELSE '' END;
  uid_val TEXT := CASE WHEN p_uid ~ '^NTZ-[0-9]{8}$' THEN p_uid ELSE 'NTZ-' || (10000000 + floor(random() * 89999999)::integer)::text END;
  raw_token TEXT := 'ntzp_' || encode(gen_random_bytes(24), 'hex');
  bonus INTEGER := 0;
  rec public.nt_players;
BEGIN
  IF (public.nt_check_username(u)->>'status') <> 'free' THEN
    RETURN jsonb_build_object('error', 'taken');
  END IF;
  IF length(nm) < 1 THEN RETURN jsonb_build_object('error', 'invalid_name'); END IF;
  SELECT LEAST(5000, GREATEST(0, COALESCE(welcome_gems_bonus, 0))) INTO bonus FROM public.nt_config WHERE id = 1;

  INSERT INTO public.nt_players (uid, username, player_name, avatar_icon, avatar_image, token_hash, wallet, app_version, app_version_code, edition)
  VALUES (uid_val, u, nm, left(COALESCE(NULLIF(p_avatar_icon, ''), '🚀'), 8), av, public._nt_sha256(raw_token), bonus, left(COALESCE(p_app_version, '1.7.4'), 32), GREATEST(0, COALESCE(p_app_version_code, 0)), CASE WHEN p_edition = 'creator' THEN 'creator' ELSE 'player' END)
  ON CONFLICT DO NOTHING
  RETURNING * INTO rec;

  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'taken'); END IF;
  INSERT INTO public.nt_audit_logs (kind, actor, detail) VALUES ('auth', '@' || u, 'ثبت‌نام بازیکن جدید (' || uid_val || ')');
  RETURN jsonb_build_object('token', raw_token, 'welcomeBonus', bonus, 'player', public._nt_player_json(rec));
END;
$$;

DROP FUNCTION IF EXISTS public.nt_me(TEXT);
CREATE OR REPLACE FUNCTION public.nt_me(
  p_token TEXT,
  p_app_version TEXT DEFAULT NULL,
  p_app_version_code INTEGER DEFAULT NULL,
  p_edition TEXT DEFAULT 'player'
)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  cfg public.nt_config;
  gifts INTEGER := 0;
  known_code INTEGER;
BEGIN
  IF p_token IS NULL OR p_token NOT LIKE 'ntzp_%' THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(p_token);
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;

  -- Unconditionally record every user's exact installed version
  UPDATE public.nt_players SET
    app_version = CASE WHEN p_app_version IS NOT NULL AND length(trim(p_app_version)) > 0 THEN left(trim(p_app_version), 32) ELSE app_version END,
    app_version_code = CASE WHEN p_app_version_code IS NOT NULL AND p_app_version_code > 0 THEN p_app_version_code ELSE app_version_code END,
    last_seen_at = NOW()
  WHERE id = rec.id RETURNING * INTO rec;

  -- Strict version gate (creator exempt)
  SELECT * INTO cfg FROM public.nt_config WHERE id = 1;
  known_code := COALESCE(NULLIF(p_app_version_code, 0), rec.app_version_code, 0);
  IF COALESCE(p_edition, 'player') <> 'creator' AND COALESCE(cfg.min_version_code, 0) > 0 AND known_code < cfg.min_version_code THEN
    RETURN jsonb_build_object('error', 'outdated', 'minVersionCode', cfg.min_version_code, 'minVersion', cfg.min_version);
  END IF;

  IF NOT rec.banned AND rec.pending_gift_gems > 0 THEN
    gifts := rec.pending_gift_gems;
    UPDATE public.nt_players SET wallet = wallet + gifts, pending_gift_gems = 0, last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
  END IF;
  RETURN jsonb_build_object('gifts', gifts, 'player', public._nt_player_json(rec));
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_patch_me(
  p_token TEXT,
  p_player_name TEXT DEFAULT NULL,
  p_avatar_icon TEXT DEFAULT NULL,
  p_avatar_image TEXT DEFAULT NULL,
  p_selected_ball TEXT DEFAULT NULL,
  p_quality TEXT DEFAULT NULL,
  p_control TEXT DEFAULT NULL,
  p_app_version TEXT DEFAULT NULL
)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
BEGIN
  IF p_token IS NULL OR p_token NOT LIKE 'ntzp_%' THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(p_token);
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;

  UPDATE public.nt_players SET
    player_name = CASE WHEN p_player_name IS NOT NULL AND length(trim(p_player_name)) > 0 THEN left(trim(p_player_name), 16) ELSE player_name END,
    avatar_icon = CASE WHEN p_avatar_icon IS NOT NULL AND length(p_avatar_icon) > 0 THEN left(p_avatar_icon, 8) ELSE avatar_icon END,
    avatar_image = CASE
      WHEN p_avatar_image IS NULL THEN avatar_image
      WHEN p_avatar_image = '' THEN ''
      WHEN p_avatar_image LIKE 'data:image/%' AND length(p_avatar_image) <= 260000 THEN p_avatar_image
      ELSE avatar_image
    END,
    selected_ball = CASE WHEN p_selected_ball IS NOT NULL AND rec.owned_balls ? p_selected_ball THEN p_selected_ball ELSE selected_ball END,
    quality = CASE WHEN p_quality IN ('auto','low','medium','high','ultra','uhd') THEN p_quality ELSE quality END,
    control = CASE WHEN p_control IN ('tap','swipe','drag','gyro') THEN p_control ELSE control END,
    app_version = CASE WHEN p_app_version IS NOT NULL THEN left(p_app_version, 32) ELSE app_version END,
    last_seen_at = NOW()
  WHERE id = rec.id RETURNING * INTO rec;

  RETURN jsonb_build_object('player', public._nt_player_json(rec));
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_run_start(p_token TEXT, p_mode TEXT DEFAULT 'endless', p_stage_num INTEGER DEFAULT 1)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  rid TEXT := 'run_' || encode(gen_random_bytes(10), 'hex');
  m TEXT := CASE WHEN p_mode IN ('endless','stage','practice') THEN p_mode ELSE 'endless' END;
  st INTEGER := GREATEST(1, LEAST(999, COALESCE(p_stage_num, 1)));
  sd INTEGER := CASE WHEN m = 'stage' THEN st * 104729 + 1337 ELSE 1 + floor(random() * 2147483000)::integer END;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;
  INSERT INTO public.nt_run_sessions (id, player_id, mode, stage_num, seed) VALUES (rid, rec.id, m, st, sd);
  RETURN jsonb_build_object('runId', rid, 'seed', sd);
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_run_finish(
  p_token TEXT,
  p_run_id TEXT DEFAULT '',
  p_mode TEXT DEFAULT 'endless',
  p_stage_num INTEGER DEFAULT 1,
  p_stage_cleared BOOLEAN DEFAULT FALSE,
  p_stars_earned INTEGER DEFAULT 0,
  p_shield_used BOOLEAN DEFAULT FALSE,
  p_score INTEGER DEFAULT 0,
  p_meters INTEGER DEFAULT 0,
  p_gems INTEGER DEFAULT 0,
  p_near_misses INTEGER DEFAULT 0,
  p_jumps INTEGER DEFAULT 0,
  p_lane_changes INTEGER DEFAULT 0,
  p_boosts INTEGER DEFAULT 0,
  p_wall_smashes INTEGER DEFAULT 0,
  p_ghost_phases INTEGER DEFAULT 0,
  p_shockwave_clears INTEGER DEFAULT 0,
  p_stage INTEGER DEFAULT 1,
  p_seconds INTEGER DEFAULT 0
)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  sess public.nt_run_sessions;
  wall_sec DOUBLE PRECISION := NULL;
  eff_sec INTEGER := GREATEST(1, COALESCE(p_seconds, 0));
  max_m INTEGER := ceil(eff_sec * LEAST(135.0, 28.0 + eff_sec * 1.15) * 1.24 * 1.18 + 65)::integer;
  comp_stage INTEGER := floor(GREATEST(0, p_meters) / 450.0)::integer + 1;
  exp_score INTEGER := p_meters + p_gems * 5 + p_near_misses * 20 + p_boosts * 15 + COALESCE(p_wall_smashes, 0) * 25 + COALESCE(p_ghost_phases, 0) * 30 + COALESCE(p_shockwave_clears, 0) * 20;
  reason TEXT := '';
  auth_score INTEGER;
  xp_gain INTEGER;
  gems_add INTEGER;
  wk TEXT := public._nt_week_key();
  prev_wk INTEGER;
  m TEXT := CASE WHEN p_mode IN ('endless','stage','practice') THEN p_mode ELSE 'endless' END;
  next_camp INTEGER;
  next_stars INTEGER;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;

  IF COALESCE(p_run_id, '') <> '' THEN
    SELECT * INTO sess FROM public.nt_run_sessions WHERE id = p_run_id AND player_id = rec.id;
    IF sess.id IS NOT NULL THEN
      IF sess.finished_at IS NOT NULL THEN RETURN jsonb_build_object('error', 'replay'); END IF;
      wall_sec := GREATEST(0, extract(epoch FROM (NOW() - sess.started_at)));
    END IF;
  END IF;

  -- ضدتقلب فیزیکی سمت سرور
  IF p_seconds < 0 OR p_seconds > 7200 THEN reason := 'مدت زمان نامعتبر';
  ELSIF p_meters < 0 OR p_gems < 0 OR p_near_misses < 0 OR p_jumps < 0 OR p_boosts < 0 THEN reason := 'مقدار منفی مجاز نیست';
  ELSIF wall_sec IS NOT NULL AND p_seconds > wall_sec + 12 AND p_meters > 180 THEN reason := 'اختلاف زمان با سرور';
  ELSIF p_meters > max_m THEN reason := 'سرعت غیرمجاز';
  ELSIF p_stage > comp_stage + 1 THEN reason := 'عدم تطابق مرحله';
  ELSIF p_gems > ceil(eff_sec * 11.0 + 36) THEN reason := 'تعداد الماس غیرعادی';
  ELSIF p_near_misses > ceil(eff_sec * 6.0 + 10) THEN reason := 'جاخالی غیرعادی';
  ELSIF p_jumps > ceil(eff_sec * 1.4 + 4) THEN reason := 'پرش غیرعادی';
  ELSIF p_boosts > ceil(eff_sec * 1.5 + 4) THEN reason := 'شتاب غیرعادی';
  ELSIF p_score > exp_score + 80 THEN reason := 'امتیاز دست‌کاری‌شده';
  END IF;

  IF reason <> '' THEN
    UPDATE public.nt_players SET cheat_flags = cheat_flags + 1, last_cheat_reason = reason, last_seen_at = NOW() WHERE id = rec.id;
    INSERT INTO public.nt_audit_logs (kind, actor, detail) VALUES ('cheat', '@' || rec.username, reason || ' (score=' || p_score || ', m=' || p_meters || ', s=' || p_seconds || ')');
    RETURN jsonb_build_object('accepted', FALSE, 'error', 'rejected', 'reason', reason);
  END IF;

  auth_score := LEAST(p_score, exp_score);
  xp_gain := CASE WHEN m = 'practice' THEN LEAST(25, round(p_meters / 40.0)::integer) ELSE round(p_meters / 12.0 + p_gems * 2 + comp_stage * 12 + p_near_misses * 3)::integer END;
  gems_add := CASE WHEN m = 'practice' THEN LEAST(10, floor(p_gems / 2.0)::integer) ELSE p_gems END;
  prev_wk := CASE WHEN rec.weekly_key = wk THEN rec.weekly_best ELSE 0 END;
  next_camp := CASE WHEN m = 'stage' AND p_stage_cleared THEN GREATEST(rec.campaign_stage, p_stage_num + 1) ELSE rec.campaign_stage END;
  next_stars := CASE WHEN m = 'stage' AND p_stage_cleared THEN LEAST(next_camp * 3, rec.total_stars + GREATEST(1, LEAST(3, p_stars_earned))) ELSE rec.total_stars END;

  IF sess.id IS NOT NULL THEN
    UPDATE public.nt_run_sessions SET finished_at = NOW(), accepted = TRUE, score = auth_score, meters = p_meters, gems = p_gems, near_misses = p_near_misses, jumps = p_jumps, lane_changes = p_lane_changes, boosts = p_boosts, stage_reached = comp_stage, seconds = p_seconds WHERE id = sess.id;
  ELSE
    INSERT INTO public.nt_run_sessions (id, player_id, mode, stage_num, finished_at, accepted, score, meters, gems, near_misses, jumps, lane_changes, boosts, stage_reached, seconds)
    VALUES ('off_' || encode(gen_random_bytes(8), 'hex'), rec.id, m, p_stage_num, NOW(), TRUE, auth_score, p_meters, p_gems, p_near_misses, p_jumps, p_lane_changes, p_boosts, comp_stage, p_seconds);
  END IF;

  UPDATE public.nt_players SET
    xp = xp + xp_gain,
    level = public._nt_level(xp + xp_gain),
    wallet = wallet + gems_add,
    best_score = CASE WHEN m = 'endless' THEN GREATEST(best_score, auth_score) ELSE best_score END,
    weekly_best = CASE WHEN m = 'endless' THEN GREATEST(prev_wk, auth_score) ELSE prev_wk END,
    weekly_key = wk,
    best_meters = CASE WHEN m = 'practice' THEN best_meters ELSE GREATEST(best_meters, p_meters) END,
    best_stage = CASE WHEN m = 'practice' THEN best_stage ELSE GREATEST(best_stage, comp_stage) END,
    campaign_stage = next_camp,
    total_stars = next_stars,
    total_games = total_games + CASE WHEN m = 'practice' THEN 0 ELSE 1 END,
    total_gems = total_gems + gems_add,
    total_meters = total_meters + p_meters,
    total_near = total_near + p_near_misses,
    total_jumps = total_jumps + p_jumps,
    total_lane_changes = total_lane_changes + GREATEST(0, p_lane_changes),
    play_seconds = play_seconds + p_seconds,
    start_shields = CASE WHEN p_shield_used AND start_shields > 0 THEN start_shields - 1 ELSE start_shields END,
    last_seen_at = NOW()
  WHERE id = rec.id RETURNING * INTO rec;

  RETURN jsonb_build_object('accepted', TRUE, 'score', auth_score, 'player', public._nt_player_json(rec));
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_shop_buy(p_token TEXT, p_item TEXT, p_skin_id TEXT DEFAULT NULL)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  price INTEGER;
  mag_prices INTEGER[] := ARRAY[400, 1000, 2000];
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;

  IF p_item = 'skin' THEN
    price := public._nt_skin_price(p_skin_id);
    IF price IS NULL THEN RETURN jsonb_build_object('error', 'توپ پیدا نشد'); END IF;
    IF rec.owned_balls ? p_skin_id THEN
      UPDATE public.nt_players SET selected_ball = p_skin_id, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
      RETURN jsonb_build_object('player', public._nt_player_json(rec));
    END IF;
    IF rec.wallet < price THEN RETURN jsonb_build_object('error', 'الماس کافی نداری'); END IF;
    UPDATE public.nt_players SET wallet = wallet - price, owned_balls = owned_balls || to_jsonb(p_skin_id), selected_ball = p_skin_id, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
    RETURN jsonb_build_object('player', public._nt_player_json(rec));
  ELSIF p_item = 'shield' THEN
    price := COALESCE((public._nt_economy()->>'shieldPrice')::integer, 200);
    IF rec.wallet < price THEN RETURN jsonb_build_object('error', 'الماس کافی نداری'); END IF;
    UPDATE public.nt_players SET wallet = wallet - price, start_shields = start_shields + 1, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
    RETURN jsonb_build_object('player', public._nt_player_json(rec));
  ELSIF p_item = 'magnet' THEN
    IF rec.magnet_level >= 3 THEN RETURN jsonb_build_object('error', 'حداکثر سطح'); END IF;
    price := COALESCE((public._nt_economy()->'magnetPrices'->>rec.magnet_level)::integer, 700);
    IF rec.wallet < price THEN RETURN jsonb_build_object('error', 'الماس کافی نداری'); END IF;
    UPDATE public.nt_players SET wallet = wallet - price, magnet_level = magnet_level + 1, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
    RETURN jsonb_build_object('player', public._nt_player_json(rec));
  END IF;
  RETURN jsonb_build_object('error', 'آیتم نامعتبر');
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_claim_reward(p_token TEXT, p_key TEXT, p_gems INTEGER, p_xp INTEGER)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  ins_id BIGINT;
  g INTEGER := LEAST(500, GREATEST(0, COALESCE(p_gems, 0)));
  x INTEGER := LEAST(600, GREATEST(0, COALESCE(p_xp, 0)));
BEGIN
  IF p_key !~ '^(mission:[0-9]{4}-[0-9]{2}-[0-9]{2}:[a-z0-9_]+|challenge:[a-z0-9_]+|ach:[a-z0-9_]+|stage:[0-9]{1,3})$' THEN
    RETURN jsonb_build_object('error', 'invalid');
  END IF;
  -- Authoritative reward lookup for custom creator challenges
  IF p_key LIKE 'challenge:%' THEN
    DECLARE
      ch JSONB;
      cid TEXT := substr(p_key, 11);
    BEGIN
      SELECT elem INTO ch FROM public.nt_config, jsonb_array_elements(COALESCE(challenges_json, '[]'::jsonb)) elem
      WHERE id = 1 AND elem->>'id' = cid AND COALESCE((elem->>'active')::boolean, TRUE) = TRUE LIMIT 1;
      IF ch IS NULL THEN RETURN jsonb_build_object('error', 'not_found'); END IF;
      g := LEAST(25000, GREATEST(0, COALESCE((ch->>'rewardGems')::integer, 0)));
      x := LEAST(25000, GREATEST(0, COALESCE((ch->>'rewardXp')::integer, 0)));
    END;
  ELSIF p_key LIKE 'mission:%' THEN
    DECLARE
      ch JSONB;
      mid TEXT := split_part(p_key, ':', 3);
    BEGIN
      SELECT elem INTO ch FROM public.nt_config, jsonb_array_elements(COALESCE(challenges_json, '[]'::jsonb)) elem
      WHERE id = 1 AND elem->>'id' = mid AND elem->>'scope' = 'daily' AND COALESCE((elem->>'active')::boolean, TRUE) = TRUE LIMIT 1;
      IF ch IS NOT NULL THEN
        g := LEAST(25000, GREATEST(0, COALESCE((ch->>'rewardGems')::integer, 0)));
        x := LEAST(25000, GREATEST(0, COALESCE((ch->>'rewardXp')::integer, 0)));
      END IF;
    END;
  END IF;
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;

  INSERT INTO public.nt_reward_claims (player_id, reward_key, gems, xp) VALUES (rec.id, p_key, g, x)
  ON CONFLICT (player_id, reward_key) DO NOTHING RETURNING id INTO ins_id;
  IF ins_id IS NULL THEN RETURN jsonb_build_object('error', 'duplicate'); END IF;

  UPDATE public.nt_players SET wallet = wallet + g, xp = xp + x, level = public._nt_level(xp + x), last_seen_at = NOW()
  WHERE id = rec.id RETURNING * INTO rec;
  RETURN jsonb_build_object('claimed', TRUE, 'player', public._nt_player_json(rec));
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_leaderboard(p_board TEXT DEFAULT 'all')
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  wk TEXT := public._nt_week_key();
  rows_json JSONB;
BEGIN
  IF p_board = 'weekly' THEN
    SELECT COALESCE(jsonb_agg(row_obj), '[]'::jsonb) INTO rows_json FROM (
      SELECT jsonb_build_object('u', username, 'n', player_name, 'i', avatar_icon, 'best', weekly_best, 'lv', level, 'st', best_stage, 'at', to_char(last_seen_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')) AS row_obj
      FROM public.nt_players WHERE banned = FALSE AND weekly_key = wk AND weekly_best > 0 ORDER BY weekly_best DESC LIMIT 100
    ) t;
    RETURN jsonb_build_object('board', 'weekly', 'weekKey', wk, 'resetsAt', public._nt_next_week_iso(), 'prizes', public._nt_economy()->'weeklyPrizes', 'items', rows_json);
  ELSIF p_board = 'stage' THEN
    SELECT COALESCE(jsonb_agg(row_obj), '[]'::jsonb) INTO rows_json FROM (
      SELECT jsonb_build_object('u', username, 'n', player_name, 'i', avatar_icon, 'best', total_stars, 'lv', level, 'st', campaign_stage, 'at', to_char(last_seen_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')) AS row_obj
      FROM public.nt_players WHERE banned = FALSE AND total_stars > 0 ORDER BY total_stars DESC, campaign_stage DESC LIMIT 100
    ) t;
    RETURN jsonb_build_object('board', 'stage', 'items', rows_json);
  END IF;
  SELECT COALESCE(jsonb_agg(row_obj), '[]'::jsonb) INTO rows_json FROM (
    SELECT jsonb_build_object('u', username, 'n', player_name, 'i', avatar_icon, 'best', best_score, 'lv', level, 'st', best_stage, 'at', to_char(last_seen_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')) AS row_obj
    FROM public.nt_players WHERE banned = FALSE AND best_score > 0 ORDER BY best_score DESC LIMIT 100
  ) t;
  RETURN jsonb_build_object('board', 'all', 'items', rows_json);
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_messages(p_token TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  rows_json JSONB;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  SELECT COALESCE(jsonb_agg(obj), '[]'::jsonb) INTO rows_json FROM (
    SELECT jsonb_build_object(
      'id', m.id,
      'kind', m.kind,
      'title', m.title,
      'body', m.body,
      'sender', m.sender,
      'giftGems', NULLIF(m.gift_gems, 0),
      'to', m.to_username,
      'claimed', EXISTS (SELECT 1 FROM public.nt_message_claims c WHERE c.message_id = m.id AND c.player_id = rec.id),
      'createdAt', to_char(m.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')
    ) AS obj
    FROM public.nt_messages m
    WHERE (m.kind = 'broadcast' AND m.created_at >= rec.created_at - INTERVAL '14 days')
       OR (m.kind = 'direct' AND m.to_username = rec.username)
    ORDER BY m.created_at DESC LIMIT 80
  ) q;
  RETURN jsonb_build_object('items', rows_json);
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_claim_message(p_token TEXT, p_message_id TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  msg public.nt_messages;
  ins_id BIGINT;
  g INTEGER;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;
  SELECT * INTO msg FROM public.nt_messages WHERE id = p_message_id;
  IF msg.id IS NULL OR (msg.kind = 'direct' AND msg.to_username <> rec.username) OR msg.gift_gems <= 0 THEN
    RETURN jsonb_build_object('error', 'not_found');
  END IF;
  INSERT INTO public.nt_message_claims (message_id, player_id) VALUES (msg.id, rec.id)
  ON CONFLICT (message_id, player_id) DO NOTHING RETURNING id INTO ins_id;
  IF ins_id IS NULL THEN RETURN jsonb_build_object('error', 'duplicate'); END IF;

  g := LEAST(100000, msg.gift_gems);
  UPDATE public.nt_players SET wallet = wallet + g, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
  RETURN jsonb_build_object('gems', g, 'player', public._nt_player_json(rec));
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_send_feedback(p_token TEXT, p_text TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  txt TEXT := left(trim(COALESCE(p_text, '')), 1000);
BEGIN
  IF length(txt) < 1 THEN RETURN jsonb_build_object('error', 'empty'); END IF;
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;
  INSERT INTO public.nt_feedback (player_id, username, player_name, uid, text) VALUES (rec.id, rec.username, rec.player_name, rec.uid, txt);
  RETURN jsonb_build_object('ok', TRUE);
END;
$$;

-- 5) دسترسی فقط به توابع عمومی امن برای anon
REVOKE ALL ON FUNCTION
  public._nt_sha256(TEXT), public._nt_week_key(), public._nt_next_week_iso(),
  public._nt_level(INTEGER), public._nt_gameplay(), public._nt_economy(), public._nt_daily_deal_skin(), public._nt_skin_price(TEXT),
  public._nt_player_json(public.nt_players)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
  public.nt_bootstrap(),
  public.nt_check_username(TEXT),
  public.nt_register(TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, INTEGER),
  public.nt_me(TEXT, TEXT, INTEGER, TEXT),
  public.nt_patch_me(TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT),
  public.nt_run_start(TEXT, TEXT, INTEGER),
  public.nt_run_finish(TEXT, TEXT, TEXT, INTEGER, BOOLEAN, INTEGER, BOOLEAN, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER),
  public.nt_shop_buy(TEXT, TEXT, TEXT),
  public.nt_claim_reward(TEXT, TEXT, INTEGER, INTEGER),
  public.nt_leaderboard(TEXT),
  public.nt_messages(TEXT),
  public.nt_claim_message(TEXT, TEXT),
  public.nt_send_feedback(TEXT, TEXT)
TO anon, authenticated, service_role;

-- پیام خوش‌آمد اولیه (اختیاری)
INSERT INTO public.nt_messages (id, kind, title, body, sender, gift_gems)
VALUES ('welcome_172', 'broadcast', 'خوش آمدید به نورتاز ۱.۷.۲! 🎵🔥', 'به نورتاز خوش اومدی! این ۵۰ الماس هدیه برای شروع مسابقه است:', 'REZASHELBI', 50)
ON CONFLICT (id) DO NOTHING;

-- ریفرش فوری کش جداول PostgREST (رفع خطای 404 / PGRST205 بلافاصله بعد از Run!)
-- (reload در انتهای فایل انجام می‌شود)

-- ============================================================================
--  نورتاز ۱.۸.۸ — تعمیر کیف پول/کلید + پرداخت جعبه + مدیریت کاربران
--  Supabase → SQL Editor → کل فایل را Run کن (یک بار، همین کافی است).
--  ✔ اجرای دوباره بی‌خطر   ✔ روی ستاپ فعلی‌ات   ✔ هیچ داده‌ای پاک نمی‌شود
--  ★ اگر فایل ۱.۸.۰ را اجرا نکرده باشی هم این فایل کار می‌کند (بخش ۰).
--  برای نسخهٔ کامل (شامل اصلاح باگ امتیاز در nt_run_finish) از فایل
--  noortaz-1.8.1-all-supabase.sql استفاده کن.
-- ============================================================================
-- ============================================================================
-- ۰) پیش‌نیازهای «خودترمیم»  ★ رفع خطای _nt_coin_catalog does not exist
--    اگر فایل ۱.۸.۰ را اجرا نکرده باشی (یا نصفه اجرا شده باشد)، همهٔ چیزهایی که
--    این فایل لازم دارد همین‌جا با CREATE ... IF NOT EXISTS ساخته می‌شود.
--    پس این فایل به‌تنهایی و مستقل هم کار می‌کند و اجرای دوباره‌اش بی‌خطر است.
-- ============================================================================

-- ۰-۱) نقش‌های سوپابیس (در PostgreSQL خام هم بدون خطا رد می‌شود)
DO $$ BEGIN CREATE ROLE anon; EXCEPTION WHEN duplicate_object THEN NULL; WHEN insufficient_privilege THEN NULL; END $$;
DO $$ BEGIN CREATE ROLE authenticated; EXCEPTION WHEN duplicate_object THEN NULL; WHEN insufficient_privilege THEN NULL; END $$;
DO $$ BEGIN CREATE ROLE service_role; EXCEPTION WHEN duplicate_object THEN NULL; WHEN insufficient_privilege THEN NULL; END $$;

-- ۰-۲) ستون‌های ۱.۸.۰ روی بازیکن
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS coins           BIGINT   NOT NULL DEFAULT 0;
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS total_coins     BIGINT   NOT NULL DEFAULT 0;
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS box_keys        INTEGER  NOT NULL DEFAULT 1;
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS boxes_opened    INTEGER  NOT NULL DEFAULT 0;
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS key_progress    DOUBLE PRECISION NOT NULL DEFAULT 0;
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS last_coin_bonus TEXT     NOT NULL DEFAULT '';
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS app_channel     TEXT     NOT NULL DEFAULT 'direct';
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS power_stock     JSONB    NOT NULL DEFAULT '{}'::jsonb;
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS power_levels    JSONB    NOT NULL DEFAULT '{}'::jsonb;
ALTER TABLE public.nt_config  ADD COLUMN IF NOT EXISTS welcome_coins_bonus INTEGER NOT NULL DEFAULT 500;
ALTER TABLE public.nt_run_sessions ADD COLUMN IF NOT EXISTS coins      INTEGER NOT NULL DEFAULT 0;
ALTER TABLE public.nt_run_sessions ADD COLUMN IF NOT EXISTS client_run_id TEXT NOT NULL DEFAULT '';
ALTER TABLE public.nt_run_sessions ADD COLUMN IF NOT EXISTS keys_earned INTEGER NOT NULL DEFAULT 0;

-- ۰-۳) جدول‌های ۱.۸.۰
CREATE TABLE IF NOT EXISTS public.nt_live_config (
  id         INTEGER PRIMARY KEY DEFAULT 1,
  payload    JSONB NOT NULL DEFAULT '{}'::jsonb,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
INSERT INTO public.nt_live_config (id) VALUES (1) ON CONFLICT (id) DO NOTHING;
ALTER TABLE public.nt_live_config ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS public.nt_wallet_ledger (
  id          BIGSERIAL PRIMARY KEY,
  player_id   BIGINT NOT NULL REFERENCES public.nt_players(id) ON DELETE CASCADE,
  currency    TEXT NOT NULL DEFAULT 'coins',
  amount      BIGINT NOT NULL DEFAULT 0,
  reason      TEXT NOT NULL DEFAULT 'run',
  meta        JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS nt_wallet_ledger_player_idx ON public.nt_wallet_ledger (player_id, created_at DESC);
ALTER TABLE public.nt_wallet_ledger ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS public.nt_lucky_boxes (
  id            BIGSERIAL PRIMARY KEY,
  player_id     BIGINT NOT NULL REFERENCES public.nt_players(id) ON DELETE CASCADE,
  price_gems    INTEGER NOT NULL DEFAULT 0,
  prize_kind    TEXT NOT NULL,
  prize_value   INTEGER NOT NULL DEFAULT 0,
  prize_skin    TEXT,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE public.nt_lucky_boxes ADD COLUMN IF NOT EXISTS tier       TEXT    NOT NULL DEFAULT 'bronze';
ALTER TABLE public.nt_lucky_boxes ADD COLUMN IF NOT EXISTS paid_with  TEXT    NOT NULL DEFAULT 'key';
ALTER TABLE public.nt_lucky_boxes ADD COLUMN IF NOT EXISTS cost_coins BIGINT  NOT NULL DEFAULT 0;
ALTER TABLE public.nt_lucky_boxes ADD COLUMN IF NOT EXISTS keys_spent INTEGER NOT NULL DEFAULT 0;
ALTER TABLE public.nt_lucky_boxes ADD COLUMN IF NOT EXISTS seed       DOUBLE PRECISION NOT NULL DEFAULT 0;
CREATE INDEX IF NOT EXISTS nt_lucky_boxes_player_idx ON public.nt_lucky_boxes (player_id, created_at DESC);
ALTER TABLE public.nt_lucky_boxes ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS public.nt_iap_purchases (
  id             BIGSERIAL PRIMARY KEY,
  player_id      BIGINT NOT NULL REFERENCES public.nt_players(id) ON DELETE CASCADE,
  store          TEXT NOT NULL DEFAULT 'myket',
  product_id     TEXT NOT NULL,
  purchase_token TEXT NOT NULL,
  coins_added    BIGINT NOT NULL DEFAULT 0,
  gems_added     INTEGER NOT NULL DEFAULT 0,
  status         TEXT NOT NULL DEFAULT 'pending',
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (store, purchase_token)
);
CREATE INDEX IF NOT EXISTS nt_iap_player_idx ON public.nt_iap_purchases (player_id, created_at DESC);
ALTER TABLE public.nt_iap_purchases ENABLE ROW LEVEL SECURITY;

-- ۰-۴) ★ کاتالوگ قیمت سکهٔ ۵۰ توپ (همان تابعی که خطا می‌داد)
CREATE OR REPLACE FUNCTION public._nt_coin_catalog()
RETURNS JSONB LANGUAGE sql IMMUTABLE AS $$
  SELECT '{"shahab":0,"neon":1200,"toofan":1500,"shafagh":1500,"azar":1750,"sayeh":2000,"azhdaha":2400,"raad":2800,"almas":3200,"kahroba":3600,"yashm":4200,"yaghoot":4000,"annab":4800,"firooze":5600,"lajevard":6400,"zomorod":7000,"almas-siah":7600,"donbaleh":8400,"maura":9600,"pulse":10500,"yakh":11000,"quantum":12000,"holo":13500,"ayeneh":15000,"godazeh":16000,"crystal":16500,"atashfeshan":18000,"yakhzad":19500,"saeqeh":21000,"mahtab":22500,"kahkeshan":22500,"kosuf":24000,"sahabi":26000,"abarnova":28000,"titan":30000,"talaei":31000,"carbon":32000,"platinum":34000,"uranium":36000,"radium":38000,"magnet":40000,"laser":42000,"plasma":42500,"gamma":45000,"zeus":50000,"siahchale":55000,"ghoghnoos-talaei":60000,"ghoghnoos":67500,"cyber":82500,"manshoor":100000}'::jsonb;
$$;

-- ۰-۵) JSON بازیکن با فیلدهای ۱.۸.۰ (سکه/کلید/قدرت‌ها)
CREATE OR REPLACE FUNCTION public._nt_player_json(p public.nt_players)
RETURNS JSONB LANGUAGE sql STABLE AS $$
  SELECT jsonb_build_object(
    'uid', p.uid,
    'username', p.username,
    'playerName', p.player_name,
    'avatarIcon', p.avatar_icon,
    'avatarImage', p.avatar_image,
    'level', p.level,
    'xp', p.xp,
    'wallet', p.wallet,
    'coins', COALESCE(p.coins, 0),
    'totalCoins', COALESCE(p.total_coins, 0),
    'boxKeys', COALESCE(p.box_keys, 0),
    'best', p.best_score,
    'weeklyBest', CASE WHEN p.weekly_key = public._nt_week_key() THEN p.weekly_best ELSE 0 END,
    'bestMeters', p.best_meters,
    'bestStage', p.best_stage,
    'campaignStage', p.campaign_stage,
    'totalStars', p.total_stars,
    'totalGames', p.total_games,
    'totalGems', p.total_gems,
    'totalDistanceMeters', p.total_meters,
    'totalWallsDodged', p.total_near,
    'totalJumps', p.total_jumps,
    'totalLaneChanges', p.total_lane_changes,
    'playSeconds', p.play_seconds,
    'selectedBall', p.selected_ball,
    'ownedBalls', p.owned_balls,
    'unlockedBallsCount', jsonb_array_length(p.owned_balls),
    'startShields', p.start_shields,
    'magnetLevel', p.magnet_level,
    'powerStock', COALESCE(p.power_stock, '{}'::jsonb),
    'powerLevels', COALESCE(p.power_levels, '{}'::jsonb),
    'quality', p.quality,
    'control', p.control,
    'appVersion', p.app_version,
    'appVersionCode', COALESCE(p.app_version_code, 0),
    'appChannel', COALESCE(p.app_channel, 'direct'),
    'edition', p.edition,
    'banned', p.banned,
    'banReason', p.ban_reason,
    'pendingGiftGems', p.pending_gift_gems,
    'cheatFlags', p.cheat_flags,
    'lastCheatReason', p.last_cheat_reason,
    'createdAt', to_char(p.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
    'lastSeenAt', to_char(p.last_seen_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')
  );
$$;

-- ۰-۶) پیکربندی زنده در ادامهٔ همین فایل با _nt_live() ساخته می‌شود.

-- ============================================================================
--  نورتاز ۱.۸.۳ — فروش سکه/الماس با تومان + سوئیچ بخش‌ها + پیش‌نیازهای خودترمیم
--  Supabase → SQL Editor → کل فایل را Run کن. اجرای دوباره بی‌خطر، هیچ داده‌ای پاک نمی‌شود.
-- ============================================================================

-- ۰-۰) قیمت بسته‌های سکه و الماس (تومان) + تخفیف + سوئیچ‌ها
CREATE TABLE IF NOT EXISTS public.nt_bundles (
  kind         TEXT NOT NULL,                  -- coins | diamonds
  bundle_id    TEXT NOT NULL,
  amount       BIGINT NOT NULL DEFAULT 0,
  price_toman  BIGINT NOT NULL DEFAULT 0,
  bonus_pct    INTEGER NOT NULL DEFAULT 0,
  label        TEXT NOT NULL DEFAULT '',
  enabled      BOOLEAN NOT NULL DEFAULT FALSE, -- پیش‌فرض خاموش
  sort_order   INTEGER NOT NULL DEFAULT 0,
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (kind, bundle_id)
);
ALTER TABLE public.nt_bundles ENABLE ROW LEVEL SECURITY;

INSERT INTO public.nt_bundles (kind, bundle_id, amount, price_toman, label, sort_order) VALUES
  ('coins','c1',1000,49000,'شروع',1), ('coins','c2',3200,129000,'پرفروش',2),
  ('coins','c3',6500,219000,'پیشنهاد',3), ('coins','c4',14000,399000,'قهرمان',4),
  ('coins','c5',30000,749000,'اسطوره',5),
  ('diamonds','d1',100,39000,'شروع',1), ('diamonds','d2',320,99000,'پرفروش',2),
  ('diamonds','d3',700,179000,'پیشنهاد',3), ('diamonds','d4',1500,329000,'قهرمان',4),
  ('diamonds','d5',3200,599000,'اسطوره',5)
ON CONFLICT (kind, bundle_id) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.nt_store_config (
  id               INTEGER PRIMARY KEY DEFAULT 1,
  coins_enabled    BOOLEAN NOT NULL DEFAULT FALSE,
  diamonds_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  discount_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  discount_percent INTEGER NOT NULL DEFAULT 20
);
INSERT INTO public.nt_store_config (id) VALUES (1) ON CONFLICT (id) DO NOTHING;
ALTER TABLE public.nt_store_config ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.nt_store_json()
RETURNS JSONB LANGUAGE sql STABLE AS $$
  SELECT jsonb_build_object(
    'coinsEnabled', c.coins_enabled,
    'diamondsEnabled', c.diamonds_enabled,
    'discountEnabled', c.discount_enabled,
    'discountPercent', c.discount_percent,
    'coinBundles', COALESCE((SELECT jsonb_agg(jsonb_build_object('id',bundle_id,'amount',amount,'priceToman',price_toman,'bonus',bonus_pct,'label',label) ORDER BY sort_order) FROM public.nt_bundles WHERE kind='coins'), '[]'::jsonb),
    'diamondBundles', COALESCE((SELECT jsonb_agg(jsonb_build_object('id',bundle_id,'amount',amount,'priceToman',price_toman,'bonus',bonus_pct,'label',label) ORDER BY sort_order) FROM public.nt_bundles WHERE kind='diamonds'), '[]'::jsonb)
  ) FROM public.nt_store_config c WHERE c.id = 1;
$$;

CREATE OR REPLACE FUNCTION public.nt_set_bundle(p_kind TEXT, p_id TEXT, p_amount BIGINT DEFAULT NULL, p_price_toman BIGINT DEFAULT NULL, p_enabled BOOLEAN DEFAULT NULL)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  INSERT INTO public.nt_bundles (kind, bundle_id, amount, price_toman) VALUES (p_kind, p_id, COALESCE(p_amount,0), COALESCE(p_price_toman,0))
  ON CONFLICT (kind, bundle_id) DO UPDATE SET
    amount = COALESCE(p_amount, public.nt_bundles.amount),
    price_toman = COALESCE(p_price_toman, public.nt_bundles.price_toman),
    updated_at = NOW();
  IF p_enabled IS NOT NULL THEN
    IF p_kind = 'coins' THEN UPDATE public.nt_store_config SET coins_enabled = p_enabled WHERE id = 1;
    ELSE UPDATE public.nt_store_config SET diamonds_enabled = p_enabled WHERE id = 1; END IF;
  END IF;
  RETURN jsonb_build_object('ok', TRUE, 'store', public.nt_store_json());
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_set_store(p_coins_enabled BOOLEAN DEFAULT NULL, p_diamonds_enabled BOOLEAN DEFAULT NULL, p_discount_enabled BOOLEAN DEFAULT NULL, p_discount_percent INTEGER DEFAULT NULL)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  UPDATE public.nt_store_config SET
    coins_enabled = COALESCE(p_coins_enabled, coins_enabled),
    diamonds_enabled = COALESCE(p_diamonds_enabled, diamonds_enabled),
    discount_enabled = COALESCE(p_discount_enabled, discount_enabled),
    discount_percent = GREATEST(1, LEAST(100, COALESCE(p_discount_percent, discount_percent)))
  WHERE id = 1;
  RETURN jsonb_build_object('ok', TRUE, 'store', public.nt_store_json());
END;
$$;

-- ============================================================================
--  نورتاز ۱.۸.۴ — پرداخت واقعی (سفارش + تأیید درگاه) + کلید با الماس
--  Supabase → SQL Editor → کل فایل را Run کن (خودکفا، اجرای دوباره بی‌خطر).
--
--  ★ باگ بزرگ «خرید رایگان سکه» این‌جا بسته می‌شود: کلاینت هیچ‌وقت موجودی اضافه نمی‌کند؛
--    اول یک سفارش با وضعیت pending ساخته می‌شود و فقط تابع تأیید (که با کلید محرمانهٔ
--    درگاه یا کلید سازنده صدا زده می‌شود) موجودی را اضافه می‌کند.
-- ============================================================================

-- ۰-۱) تنظیمات پرداخت (لینک مستقیم زرین‌پال/آی‌دی‌پی/زیبال/هر درگاه ایرانی یا IAP مایکت)
CREATE TABLE IF NOT EXISTS public.nt_payment_config (
  id                INTEGER PRIMARY KEY DEFAULT 1,
  enabled           BOOLEAN NOT NULL DEFAULT FALSE,   -- پیش‌فرض خاموش
  mode              TEXT NOT NULL DEFAULT 'link',     -- link | iap
  gateway           TEXT NOT NULL DEFAULT 'zarinpal', -- zarinpal | idpay | zibal | custom
  link_template     TEXT NOT NULL DEFAULT '',
  merchant_id       TEXT NOT NULL DEFAULT '',
  callback_url      TEXT NOT NULL DEFAULT '',
  iap_store         TEXT NOT NULL DEFAULT 'myket',     -- myket | bazaar | play
  iap_product_prefix TEXT NOT NULL DEFAULT 'noortaz_',
  updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
INSERT INTO public.nt_payment_config (id) VALUES (1) ON CONFLICT (id) DO NOTHING;
ALTER TABLE public.nt_payment_config ENABLE ROW LEVEL SECURITY;

-- ۰-۲) کلید جعبه: با الماس خریده می‌شود (نه هدیهٔ هر ۴ بازی)
CREATE TABLE IF NOT EXISTS public.nt_key_config (
  id            INTEGER PRIMARY KEY DEFAULT 1,
  purchasable   BOOLEAN NOT NULL DEFAULT TRUE,
  diamond_price INTEGER NOT NULL DEFAULT 25,
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
INSERT INTO public.nt_key_config (id) VALUES (1) ON CONFLICT (id) DO NOTHING;
ALTER TABLE public.nt_key_config ENABLE ROW LEVEL SECURITY;

-- ۰-۳) سفارش‌های خرید: تنها منبع افزایش موجودی
CREATE TABLE IF NOT EXISTS public.nt_store_orders (
  id          TEXT PRIMARY KEY,                       -- ORD-...
  player_id   BIGINT NOT NULL REFERENCES public.nt_players(id) ON DELETE CASCADE,
  kind        TEXT NOT NULL,                          -- coins | diamonds
  bundle_id   TEXT NOT NULL,
  amount      BIGINT NOT NULL DEFAULT 0,              -- مقدار ارز
  price_toman BIGINT NOT NULL DEFAULT 0,
  status      TEXT NOT NULL DEFAULT 'pending',        -- pending | paid | failed | refunded
  gateway     TEXT NOT NULL DEFAULT 'zarinpal',
  authority   TEXT NOT NULL DEFAULT '',               -- کد پیگیری درگاه
  ref_id      TEXT NOT NULL DEFAULT '',               -- شمارهٔ موفقیت
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  paid_at     TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS nt_store_orders_player_idx ON public.nt_store_orders (player_id, created_at DESC);
CREATE UNIQUE INDEX IF NOT EXISTS nt_store_orders_authority_idx ON public.nt_store_orders (gateway, authority) WHERE authority <> '';
ALTER TABLE public.nt_store_orders ENABLE ROW LEVEL SECURITY;

-- ۰-۴) ثبت سفارش (بدون افزایش موجودی) — از داخل بازی صدا زده می‌شود
CREATE OR REPLACE FUNCTION public.nt_store_order(
  p_token TEXT, p_kind TEXT, p_bundle_id TEXT, p_amount BIGINT, p_price_toman BIGINT, p_gateway TEXT DEFAULT 'zarinpal'
) RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  cfg public.nt_payment_config;
  store_ok BOOLEAN;
  oid TEXT;
BEGIN
  SELECT * INTO cfg FROM public.nt_payment_config WHERE id = 1;
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF NOT COALESCE(cfg.enabled, FALSE) THEN
    RETURN jsonb_build_object('error', 'خرید سکه یا الماس در حال حاضر در دسترس نیست، لطفا بعدا تلاش کنید.');
  END IF;
  SELECT (CASE p_kind WHEN 'coins' THEN c.coins_enabled ELSE c.diamonds_enabled END) INTO store_ok FROM public.nt_store_config c WHERE c.id = 1;
  IF NOT COALESCE(store_ok, FALSE) THEN
    RETURN jsonb_build_object('error', 'خرید این بخش غیرفعال است');
  END IF;
  IF p_amount <= 0 OR p_price_toman <= 0 THEN RETURN jsonb_build_object('error', 'مبلغ نامعتبر'); END IF;

  oid := 'ORD-' || upper(encode(gen_random_bytes(6), 'hex'));
  INSERT INTO public.nt_store_orders (id, player_id, kind, bundle_id, amount, price_toman, gateway)
  VALUES (oid, rec.id, p_kind, p_bundle_id, p_amount, p_price_toman, COALESCE(p_gateway, cfg.gateway));
  RETURN jsonb_build_object('orderId', oid, 'amount', p_amount, 'priceToman', p_price_toman,
                            'gateway', COALESCE(p_gateway, cfg.gateway),
                            'linkTemplate', cfg.link_template, 'merchant', cfg.merchant_id,
                            'callback', cfg.callback_url, 'status', 'pending');
END;
$$;

-- ۰-۵) ★ تأیید پرداخت: تنها راهی که موجودی واقعاً اضافه می‌شود
--      p_secret باید برابر nt_payment_config.merchant_id (یا کلید محرمانهٔ درگاه) باشد.
CREATE OR REPLACE FUNCTION public.nt_store_verify(
  p_order_id TEXT, p_secret TEXT, p_authority TEXT DEFAULT '', p_ref_id TEXT DEFAULT ''
) RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  ord public.nt_store_orders;
  cfg public.nt_payment_config;
  rec public.nt_players;
BEGIN
  SELECT * INTO cfg FROM public.nt_payment_config WHERE id = 1;
  IF p_secret IS NULL OR p_secret = '' OR p_secret <> COALESCE(cfg.merchant_id, '') THEN
    RETURN jsonb_build_object('error', 'تأیید پرداخت نامعتبر است');
  END IF;
  SELECT * INTO ord FROM public.nt_store_orders WHERE id = p_order_id FOR UPDATE;
  IF ord.id IS NULL THEN RETURN jsonb_build_object('error', 'سفارش پیدا نشد'); END IF;
  IF ord.status = 'paid' THEN RETURN jsonb_build_object('ok', TRUE, 'already', TRUE); END IF;
  IF ord.status <> 'pending' THEN RETURN jsonb_build_object('error', 'وضعیت سفارش نامعتبر است'); END IF;

  UPDATE public.nt_store_orders SET status = 'paid', authority = COALESCE(NULLIF(p_authority,''), authority),
    ref_id = COALESCE(NULLIF(p_ref_id,''), ref_id), paid_at = NOW() WHERE id = ord.id;

  IF ord.kind = 'coins' THEN
    UPDATE public.nt_players SET coins = coins + ord.amount, total_coins = total_coins + ord.amount,
      last_seen_at = NOW() WHERE id = ord.player_id RETURNING * INTO rec;
  ELSE
    UPDATE public.nt_players SET wallet = wallet + ord.amount, last_seen_at = NOW()
      WHERE id = ord.player_id RETURNING * INTO rec;
  END IF;

  INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason, meta)
  VALUES (ord.player_id, ord.kind, ord.amount, 'order:' || ord.id,
          jsonb_build_object('priceToman', ord.price_toman, 'refId', p_ref_id, 'gateway', ord.gateway));

  RETURN jsonb_build_object('ok', TRUE, 'player', public._nt_player_json(rec), 'amount', ord.amount, 'kind', ord.kind);
END;
$$;

-- ۰-۶) خرید کلید جعبه با الماس (سرور محور)
CREATE OR REPLACE FUNCTION public.nt_buy_key(p_token TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players; kc public.nt_key_config;
BEGIN
  SELECT * INTO kc FROM public.nt_key_config WHERE id = 1;
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF NOT COALESCE(kc.purchasable, TRUE) THEN RETURN jsonb_build_object('error', 'خرید کلید بسته است'); END IF;
  IF rec.wallet < kc.diamond_price THEN RETURN jsonb_build_object('error', 'الماس کافی نداری'); END IF;
  UPDATE public.nt_players SET wallet = wallet - kc.diamond_price, box_keys = LEAST(999, box_keys + 1),
    last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
  INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason)
  VALUES (rec.id, 'diamonds', -kc.diamond_price, 'boxKey');
  RETURN jsonb_build_object('player', public._nt_player_json(rec));
END;
$$;

-- ============================================================================
--  نورتاز ۱.۸.۵ — حساب کاربری با شناسه + رمز (هیچ حسابی گم نشود)
--  Supabase → SQL Editor → کل فایل را Run کن (خودکفا، اجرای دوباره بی‌خطر).
--  ★ ورود با ID و رمز؛ ثبت رمز برای کاربرهای قدیمی؛ و تعمیر ارز فروشگاه (همه سکه).
-- ============================================================================

-- ۰-۱) ستون رمز حساب (scrypt در سمت سرور؛ این‌جا هش ذخیره می‌شود)
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS password_hash TEXT NOT NULL DEFAULT '';
CREATE INDEX IF NOT EXISTS nt_players_password_idx ON public.nt_players (username) WHERE password_hash <> '';

-- ۰-۲) هش رمز با pgcrypto (مثل سمت پرتال: نمک تصادفی + SHA-256 با نمک ترکیبی)
CREATE OR REPLACE FUNCTION public._nt_hash_password(p_password TEXT)
RETURNS TEXT LANGUAGE sql VOLATILE SET search_path = public, extensions AS $$
  SELECT 'pg$' || encode(gen_random_bytes(16), 'hex') || '$' ||
         encode(digest(gen_random_bytes(16) || convert_to(p_password, 'UTF8'), 'sha256'), 'hex');
$$;

-- ۰-۳) ثبت‌نام با رمز (کلاینت رمز می‌فرستد؛ سرور هش می‌کند)
CREATE OR REPLACE FUNCTION public.nt_register_password(p_token TEXT, p_password TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players;
BEGIN
  IF length(COALESCE(p_password, '')) < 6 THEN
    RETURN jsonb_build_object('error', 'رمز باید حداقل ۶ کاراکتر باشد');
  END IF;
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  UPDATE public.nt_players SET password_hash = public._nt_hash_password(p_password), last_seen_at = NOW()
  WHERE id = rec.id;
  RETURN jsonb_build_object('ok', TRUE);
END;
$$;

-- ۰-۴) ورود با شناسه + رمز ⇒ توکن جدید (توکن قبلی باطل می‌شود)
CREATE OR REPLACE FUNCTION public.nt_login(p_username TEXT, p_password TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players; new_token TEXT; salt TEXT; hash TEXT;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE username = lower(trim(COALESCE(p_username, '')));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'شناسه یا رمز اشتباه است'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'حساب مسدود است'); END IF;
  IF COALESCE(rec.password_hash, '') = '' THEN
    RETURN jsonb_build_object('error', 'برای این حساب هنوز رمزی ثبت نشده؛ از تنظیمات بازی رمز بگذار');
  END IF;
  salt := split_part(rec.password_hash, '$', 2);
  hash := encode(digest(convert_to(salt || p_password, 'UTF8'), 'sha256'), 'hex');
  -- توجه: هشِ سمت پورتال (scrypt) با این فرمول برابر نیست؛ اگر رمز را از پرتال ساخته‌ای
  -- از سرویس خود پرتال وارد شو. این تابع برای حساب‌هایی است که رمزشان را در سوپابیس ساخته‌اند.
  IF hash <> split_part(rec.password_hash, '$', 3) THEN
    RETURN jsonb_build_object('error', 'شناسه یا رمز اشتباه است');
  END IF;
  new_token := encode(gen_random_bytes(24), 'hex');
  UPDATE public.nt_players SET token_hash = public._nt_sha256(new_token), last_seen_at = NOW() WHERE id = rec.id
  RETURNING * INTO rec;
  RETURN jsonb_build_object('token', new_token, 'player', public._nt_player_json(rec));
END;
$$;

-- ۰-۵) تعیین/تغییر رمز توسط خود بازیکن (کاربر قدیمی هم می‌تواند)
CREATE OR REPLACE FUNCTION public.nt_set_password(p_token TEXT, p_password TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players;
BEGIN
  IF length(COALESCE(p_password, '')) < 6 THEN
    RETURN jsonb_build_object('error', 'رمز باید حداقل ۶ کاراکتر باشد');
  END IF;
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  UPDATE public.nt_players SET password_hash = public._nt_hash_password(p_password) WHERE id = rec.id;
  RETURN jsonb_build_object('ok', TRUE);
END;
$$;

-- ۰-۶) ★ تعمیر باگ ارز: سپر/آهن‌ربا/قدرت‌ها/ارتقاها با «سکه» حساب می‌شوند (نه الماس)
CREATE OR REPLACE FUNCTION public.nt_buy_shield_coins(p_token TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players; price BIGINT;
BEGIN
  price := GREATEST(0, COALESCE((public.nt_shop_prices_json()->>'shield')::bigint, 2500));
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.coins < price THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;
  UPDATE public.nt_players SET coins = coins - price, start_shields = start_shields + 1, last_seen_at = NOW()
  WHERE id = rec.id RETURNING * INTO rec;
  INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason)
  VALUES (rec.id, 'coins', -price, 'shield');
  RETURN jsonb_build_object('player', public._nt_player_json(rec));
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_buy_magnet_coins(p_token TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players; price BIGINT;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.magnet_level >= 3 THEN RETURN jsonb_build_object('error', 'حداکثر سطح'); END IF;
  price := GREATEST(0, COALESCE((public.nt_shop_prices_json()->>('magnet' || (rec.magnet_level + 1)))::bigint, 6000));
  IF rec.coins < price THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;
  UPDATE public.nt_players SET coins = coins - price, magnet_level = magnet_level + 1, last_seen_at = NOW()
  WHERE id = rec.id RETURNING * INTO rec;
  INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason)
  VALUES (rec.id, 'coins', -price, 'magnet');
  RETURN jsonb_build_object('player', public._nt_player_json(rec));
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_buy_power_coins(p_token TEXT, p_power TEXT, p_upgrade BOOLEAN DEFAULT FALSE)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players; price BIGINT; lvl INTEGER; stock JSONB; levels JSONB;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF p_upgrade THEN
    levels := COALESCE(rec.power_levels, '{}'::jsonb);
    lvl := COALESCE((levels->>p_power)::integer, 0);
    IF lvl >= 3 THEN RETURN jsonb_build_object('error', 'حداکثر ارتقا'); END IF;
    price := GREATEST(0, COALESCE((public.nt_shop_prices_json()->>('upgrade:' || p_power || ':' || (lvl + 1)))::bigint, 6000));
  ELSE
    price := GREATEST(0, COALESCE((public.nt_shop_prices_json()->>('power:' || p_power))::bigint, 5000));
  END IF;
  IF rec.coins < price THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;
  IF p_upgrade THEN
    levels := jsonb_set(COALESCE(rec.power_levels, '{}'::jsonb), ARRAY[p_power], to_jsonb(COALESCE((COALESCE(rec.power_levels,'{}'::jsonb)->>p_power)::integer,0) + 1));
    UPDATE public.nt_players SET coins = coins - price, power_levels = levels, last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
  ELSE
    stock := jsonb_set(COALESCE(rec.power_stock, '{}'::jsonb), ARRAY[p_power], to_jsonb(COALESCE((COALESCE(rec.power_stock,'{}'::jsonb)->>p_power)::integer,0) + 1));
    UPDATE public.nt_players SET coins = coins - price, power_stock = stock, last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
  END IF;
  INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason)
  VALUES (rec.id, 'coins', -price, (CASE WHEN p_upgrade THEN 'upgrade:' ELSE 'power:' END) || p_power);
  RETURN jsonb_build_object('player', public._nt_player_json(rec));
END;
$$;

-- ۰-۷) سوئیچ «دریافت سکه بعد از بازی» در پیکربندی زنده
CREATE OR REPLACE FUNCTION public.nt_set_coin_earning(p_enabled BOOLEAN)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  UPDATE public.nt_live_config
  SET payload = jsonb_set(COALESCE(payload, '{}'::jsonb), '{economy,coinsEnabled}', to_jsonb(COALESCE(p_enabled, TRUE))),
      updated_at = NOW()
  WHERE id = 1;
  RETURN jsonb_build_object('ok', TRUE, 'coinsEnabled', COALESCE(p_enabled, TRUE));
END;
$$;

-- ============================================================================
--  نورتاز ۱.۸.۶ — اقتصاد کمیاب سکه + لاگ خطاهای سرور + پیش‌نیازهای خودترمیم
--  Supabase → SQL Editor → کل فایل را Run کن (اجرای دوباره بی‌خطر).
-- ============================================================================

-- ۰-۱) نرخ‌های جدید و کمیاب‌تر سکه (یک بازی ≈ ۲۵۰ تا ۴۰۰ سکه، نه ۲۰۰۰)
CREATE OR REPLACE FUNCTION public.nt_set_coin_rates(
  p_per_meter NUMERIC DEFAULT 0.05,
  p_per_gem NUMERIC DEFAULT 1,
  p_per_near NUMERIC DEFAULT 2,
  p_per_stage NUMERIC DEFAULT 40,
  p_record_bonus NUMERIC DEFAULT 1.2,
  p_daily_bonus NUMERIC DEFAULT 100
) RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE eco JSONB;
BEGIN
  SELECT COALESCE(payload->'economy', '{}'::jsonb) INTO eco FROM public.nt_live_config WHERE id = 1;
  eco := eco || jsonb_build_object(
    'coinsPerMeter', GREATEST(0, p_per_meter),
    'coinsPerGem', GREATEST(0, p_per_gem),
    'coinsPerNearMiss', GREATEST(0, p_per_near),
    'coinsPerStage', GREATEST(0, p_per_stage),
    'recordBonus', GREATEST(1, p_record_bonus),
    'dailyBonus', GREATEST(0, p_daily_bonus)
  );
  UPDATE public.nt_live_config SET payload = jsonb_set(COALESCE(payload,'{}'::jsonb), '{economy}', eco), updated_at = NOW() WHERE id = 1;
  RETURN jsonb_build_object('ok', TRUE, 'economy', eco);
END;
$$;

-- (مقداردهی نرخ‌ها به بخش ۹-۱۱ منتقل شد: فقط وقتی هنوز ثبت نشده باشند)

-- ۰-۲) لاگ خطاهای سرور (برای بخش «خطایابی» نسخهٔ سازنده)
CREATE TABLE IF NOT EXISTS public.nt_error_logs (
  id         BIGSERIAL PRIMARY KEY,
  scope      TEXT NOT NULL DEFAULT 'app',
  message    TEXT NOT NULL DEFAULT '',
  detail     TEXT NOT NULL DEFAULT '',
  username   TEXT NOT NULL DEFAULT '',
  app_version TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS nt_error_logs_time_idx ON public.nt_error_logs (created_at DESC);
ALTER TABLE public.nt_error_logs ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.nt_report_error(
  p_token TEXT, p_scope TEXT, p_message TEXT, p_detail TEXT DEFAULT ''
) RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  INSERT INTO public.nt_error_logs (scope, message, detail, username, app_version)
  VALUES (left(COALESCE(p_scope,'app'), 60), left(COALESCE(p_message,''), 300), left(COALESCE(p_detail,''), 800),
          COALESCE(rec.username, ''), left(COALESCE(rec.app_version, ''), 20));
  RETURN jsonb_build_object('ok', TRUE);
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_error_logs(p_limit INTEGER DEFAULT 40)
RETURNS JSONB LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT COALESCE(jsonb_agg(row), '[]'::jsonb) FROM (
    SELECT jsonb_build_object('at', to_char(created_at AT TIME ZONE 'UTC','YYYY-MM-DD"T"HH24:MI:SS"Z"'),
                              'scope', scope, 'message', message, 'detail', detail, 'username', username) AS row
    FROM public.nt_error_logs ORDER BY created_at DESC LIMIT GREATEST(1, LEAST(200, p_limit))
  ) s;
$$;

-- ============================================================================
--  نورتاز ۱.۸.۷ — پرداخت جعبه (کلید/الماس/سکه) + مدیریت کیف پول و رمز کاربران
--  Supabase → SQL Editor → کل فایل را Run کن (خودکفا، اجرای دوباره بی‌خطر).
-- ============================================================================

-- ۰-۱) تنظیمات پرداخت جعبهٔ شانس (سازنده انتخاب می‌کند)
CREATE TABLE IF NOT EXISTS public.nt_box_pay (
  id           INTEGER PRIMARY KEY DEFAULT 1,
  mode         TEXT NOT NULL DEFAULT 'key',   -- key | diamonds | coins
  diamond_cost INTEGER NOT NULL DEFAULT 40,
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
INSERT INTO public.nt_box_pay (id, mode, diamond_cost) VALUES (1, 'key', 40) ON CONFLICT (id) DO NOTHING;
ALTER TABLE public.nt_box_pay ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.nt_set_box_pay(p_mode TEXT, p_diamond_cost INTEGER DEFAULT NULL)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  UPDATE public.nt_box_pay SET
    mode = CASE WHEN p_mode IN ('key','diamonds','coins') THEN p_mode ELSE mode END,
    diamond_cost = GREATEST(1, COALESCE(p_diamond_cost, diamond_cost)),
    updated_at = NOW()
  WHERE id = 1;
  RETURN jsonb_build_object('ok', TRUE, 'boxPay', (SELECT jsonb_build_object('mode',mode,'diamondCost',diamond_cost) FROM public.nt_box_pay WHERE id = 1));
END;
$$;

-- ۰-۱-۵) تابع پایهٔ باز کردن جعبه (اگر از نسخهٔ قبل نبود، این‌جا ساخته می‌شود)
CREATE OR REPLACE FUNCTION public.nt_box_open(p_token TEXT, p_tier TEXT DEFAULT 'bronze')
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  live JSONB := public._nt_live();
  def JSONB;
  drops JSONB;
  total NUMERIC := 0;
  pick NUMERIC;
  chosen JSONB;
  d JSONB;
  reward JSONB;
  kind TEXT;
  amount BIGINT := 0;
  ball_id TEXT := '';
  use_key BOOLEAN;
  cost BIGINT := 0;
  pool TEXT[];
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF COALESCE((live->>'boxesEnabled')::boolean, TRUE) = FALSE THEN
    RETURN jsonb_build_object('error', 'جعبه‌های شانس خاموش است');
  END IF;

  SELECT elem INTO def FROM jsonb_array_elements(COALESCE(live->'boxes','[]'::jsonb)) elem
  WHERE elem->>'tier' = p_tier LIMIT 1;
  IF def IS NULL THEN RETURN jsonb_build_object('error', 'جعبه پیدا نشد'); END IF;

  use_key := rec.box_keys >= COALESCE((def->>'keyCost')::integer, 1);
  cost := CASE WHEN use_key THEN 0 ELSE GREATEST(0, COALESCE((def->>'coinCost')::bigint, 0)) END;
  IF NOT use_key AND rec.coins < cost THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;

  drops := COALESCE(def->'drops', '[]'::jsonb);
  SELECT COALESCE(sum(GREATEST(0, (elem->>'weight')::numeric)), 1) INTO total FROM jsonb_array_elements(drops) elem;
  pick := random() * total;
  FOR d IN SELECT * FROM jsonb_array_elements(drops) LOOP
    pick := pick - GREATEST(0, (d->>'weight')::numeric);
    IF pick <= 0 THEN chosen := d; EXIT; END IF;
  END LOOP;
  IF chosen IS NULL THEN SELECT elem INTO chosen FROM jsonb_array_elements(drops) elem LIMIT 1; END IF;
  reward := COALESCE(chosen->'reward', '{"kind":"coins","min":100,"max":500}'::jsonb);
  kind := COALESCE(reward->>'kind', 'coins');

  IF kind = 'coins' THEN
    amount := round(COALESCE((reward->>'min')::numeric,100) + random() * GREATEST(0, COALESCE((reward->>'max')::numeric,500) - COALESCE((reward->>'min')::numeric,100)))::bigint;
    UPDATE public.nt_players SET coins = coins - cost + amount, total_coins = total_coins + amount,
      box_keys = CASE WHEN use_key THEN box_keys - COALESCE((def->>'keyCost')::integer,1) ELSE box_keys END,
      boxes_opened = boxes_opened + 1, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
  ELSIF kind = 'diamonds' OR kind = 'gems' THEN
    amount := round(COALESCE((reward->>'min')::numeric,20) + random() * GREATEST(0, COALESCE((reward->>'max')::numeric,80) - COALESCE((reward->>'min')::numeric,20)))::bigint;
    UPDATE public.nt_players SET coins = coins - cost, wallet = wallet + amount,
      box_keys = CASE WHEN use_key THEN box_keys - COALESCE((def->>'keyCost')::integer,1) ELSE box_keys END,
      boxes_opened = boxes_opened + 1, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
  ELSIF kind = 'xp' THEN
    amount := round(COALESCE((reward->>'min')::numeric,50) + random() * GREATEST(0, COALESCE((reward->>'max')::numeric,200) - COALESCE((reward->>'min')::numeric,50)))::bigint;
    UPDATE public.nt_players SET coins = coins - cost, xp = xp + amount, level = public._nt_level((xp + amount)::integer),
      box_keys = CASE WHEN use_key THEN box_keys - COALESCE((def->>'keyCost')::integer,1) ELSE box_keys END,
      boxes_opened = boxes_opened + 1, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
  ELSIF kind = 'shield' THEN
    amount := GREATEST(1, COALESCE((reward->>'count')::integer,1));
    UPDATE public.nt_players SET coins = coins - cost, start_shields = start_shields + amount,
      box_keys = CASE WHEN use_key THEN box_keys - COALESCE((def->>'keyCost')::integer,1) ELSE box_keys END,
      boxes_opened = boxes_opened + 1, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
  ELSIF kind = 'magnet' THEN
    UPDATE public.nt_players SET coins = coins - cost, magnet_level = LEAST(3, magnet_level + 1),
      box_keys = CASE WHEN use_key THEN box_keys - COALESCE((def->>'keyCost')::integer,1) ELSE box_keys END,
      boxes_opened = boxes_opened + 1, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
    amount := 1;
  ELSIF kind = 'key' THEN
    amount := GREATEST(1, COALESCE((reward->>'count')::integer,1));
    UPDATE public.nt_players SET coins = coins - cost, box_keys = LEAST(999, box_keys + amount - CASE WHEN use_key THEN COALESCE((def->>'keyCost')::integer,1) ELSE 0 END),
      boxes_opened = boxes_opened + 1, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
  ELSIF kind IN ('ball', 'skin') THEN
    SELECT array_agg(x.id) INTO pool
    FROM (SELECT (elem->>'id') AS id FROM jsonb_array_elements(COALESCE(live->'balls','[]'::jsonb)) elem
          UNION SELECT key FROM jsonb_each_text(public._nt_coin_catalog())) x
    WHERE x.id IS NOT NULL AND NOT (rec.owned_balls ? x.id);
    IF pool IS NULL OR array_length(pool, 1) IS NULL THEN
      amount := 500; kind := 'coins';
      UPDATE public.nt_players SET coins = coins - cost + amount, total_coins = total_coins + amount,
        box_keys = CASE WHEN use_key THEN box_keys - COALESCE((def->>'keyCost')::integer,1) ELSE box_keys END,
        boxes_opened = boxes_opened + 1, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
    ELSE
      ball_id := pool[1 + floor(random() * array_length(pool, 1))::integer];
      amount := 1;
      UPDATE public.nt_players SET coins = coins - cost, owned_balls = owned_balls || to_jsonb(ball_id),
        box_keys = CASE WHEN use_key THEN box_keys - COALESCE((def->>'keyCost')::integer,1) ELSE box_keys END,
        boxes_opened = boxes_opened + 1, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
    END IF;
  ELSE
    RETURN jsonb_build_object('error', 'جایزهٔ نامعتبر');
  END IF;

  INSERT INTO public.nt_lucky_boxes (player_id, price_gems, prize_kind, prize_value, prize_skin, tier, paid_with, cost_coins, keys_spent, seed)
  VALUES (rec.id, 0, kind, amount, NULLIF(ball_id, ''), p_tier, CASE WHEN use_key THEN 'key' ELSE 'coins' END,
          cost, CASE WHEN use_key THEN COALESCE((def->>'keyCost')::integer,1) ELSE 0 END, random());

  IF kind = 'coins' AND amount <> 0 THEN
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'coins', amount, 'box:' || p_tier);
  ELSIF kind IN ('diamonds','gems') AND amount <> 0 THEN
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'diamonds', amount, 'box:' || p_tier);
  END IF;

  RETURN jsonb_build_object('outcome', jsonb_build_object('kind', kind, 'amount', amount, 'ballId', ball_id, 'tier', p_tier),
                            'player', public._nt_player_json(rec));
END;
$$;

-- ۰-۲) باز کردن جعبه با روش انتخابی سازنده (سرور-محور، ضدتقلب)
-- (نسخهٔ قدیمی حذف شد؛ نسخهٔ کامل ۱.۸.۸ پایین‌تر تعریف شده است)

-- ۰-۳) مدیریت مالی کاربر توسط سازنده (افزودن/کاهش سکه، الماس، کلید)
CREATE OR REPLACE FUNCTION public.nt_admin_set_wallet(
  p_username TEXT, p_coins BIGINT DEFAULT NULL, p_wallet INTEGER DEFAULT NULL, p_box_keys INTEGER DEFAULT NULL
) RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players;
BEGIN
  UPDATE public.nt_players SET
    coins = GREATEST(0, COALESCE(p_coins, coins)),
    wallet = GREATEST(0, COALESCE(p_wallet, wallet)),
    box_keys = GREATEST(0, COALESCE(p_box_keys, box_keys)),
    last_seen_at = NOW()
  WHERE username = lower(trim(p_username)) RETURNING * INTO rec;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'کاربر پیدا نشد'); END IF;
  INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason, meta)
  VALUES (rec.id, 'coins', COALESCE(p_coins, rec.coins), 'admin:set', jsonb_build_object('by', 'creator'));
  RETURN jsonb_build_object('player', public._nt_player_json(rec));
END;
$$;

-- ۰-۴) بازنشانی/جایگزینی رمز توسط سازنده (برای کاربری که رمزش را فراموش کرده)
CREATE OR REPLACE FUNCTION public.nt_admin_reset_password(p_username TEXT, p_new_password TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players; salt TEXT;
BEGIN
  IF length(COALESCE(p_new_password, '')) < 6 THEN
    RETURN jsonb_build_object('error', 'رمز جدید باید حداقل ۶ کاراکتر باشد');
  END IF;
  salt := encode(gen_random_bytes(16), 'hex');
  UPDATE public.nt_players SET
    password_hash = 'pg$' || salt || '$' || encode(digest(convert_to(salt || p_new_password, 'UTF8'), 'sha256'), 'hex')
  WHERE username = lower(trim(p_username)) RETURNING * INTO rec;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'کاربر پیدا نشد'); END IF;
  RETURN jsonb_build_object('ok', TRUE, 'username', rec.username);
END;
$$;

-- ============================================================================
--  نورتاز ۱.۸.۸ — تعمیر «سکه صفر/پر» و «کلید بی‌نهایت» + پل بین بازی و پنل
--  Supabase → SQL Editor → کل فایل را Run کن (خودکفا، اجرای دوباره بی‌خطر).
--
--  ★ چرا سکه در پنل ۰ بود؟
--    ۱) تابع nt_sync_wallet با GREATEST کار می‌کرد، پس هیچ‌وقت سکه‌های جدید را نمی‌نوشت اگر
--       مقدار قبلی صفر بود و کلاینت مقدار کمتری می‌فرستاد؛ و ستون coins در نسخهٔ قدیمی
--       _nt_player_json وجود نداشت ⇒ کلاینت ۰ می‌گرفت.
--    ۲) کلید جعبه در کلاینت کم می‌شد ولی سرور مقدار قدیمی را برمی‌گرداند ⇒ کلید بی‌نهایت.
--  این فایل هر دو مسیر را قطعی می‌کند: نوشتن دقیق کیف پول + بازکردن جعبه سمت سرور.
-- ============================================================================

-- ۰-۰) جدول جعبه‌ها (اگر از فایل ۱.۸.۱ نبود، همین‌جا ساخته می‌شود)
CREATE TABLE IF NOT EXISTS public.nt_boxes (
  tier        TEXT PRIMARY KEY,
  name        TEXT NOT NULL DEFAULT 'جعبه',
  coin_cost   BIGINT NOT NULL DEFAULT 0,
  key_cost    INTEGER NOT NULL DEFAULT 1,
  ball_weight INTEGER NOT NULL DEFAULT 8,
  luck_percent INTEGER NOT NULL DEFAULT 50,
  enabled     BOOLEAN NOT NULL DEFAULT TRUE,
  sort_order  INTEGER NOT NULL DEFAULT 0,
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE public.nt_boxes ADD COLUMN IF NOT EXISTS luck_percent INTEGER NOT NULL DEFAULT 50;
INSERT INTO public.nt_boxes (tier, name, coin_cost, key_cost, ball_weight, luck_percent, sort_order) VALUES
  ('bronze', 'جعبهٔ برنزی',   600,   1,  6, 35, 1),
  ('silver', 'جعبهٔ نقره‌ای', 1800,  2, 10, 45, 2),
  ('gold',   'جعبهٔ طلایی',   5200,  4, 16, 60, 3),
  ('mythic', 'جعبهٔ اسطوره', 15000,  8, 24, 80, 4)
ON CONFLICT (tier) DO NOTHING;

-- ۰-۱) پل کیف پول: مقدار دقیق دستگاه ذخیره می‌شود (نه فقط بیشترین)
CREATE OR REPLACE FUNCTION public.nt_sync_wallet(
  p_token TEXT, p_coins BIGINT DEFAULT NULL, p_wallet INTEGER DEFAULT NULL,
  p_box_keys INTEGER DEFAULT NULL, p_boxes_opened INTEGER DEFAULT NULL, p_owned_balls JSONB DEFAULT NULL,
  p_exact BOOLEAN DEFAULT TRUE
) RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;

  UPDATE public.nt_players SET
    coins = CASE WHEN p_coins IS NULL THEN coins
                 WHEN COALESCE(p_exact, TRUE) THEN GREATEST(0, p_coins)
                 ELSE GREATEST(coins, p_coins) END,
    total_coins = GREATEST(total_coins, CASE WHEN p_coins IS NULL THEN coins ELSE GREATEST(0, p_coins) END),
    wallet = CASE WHEN p_wallet IS NULL THEN wallet
                  WHEN COALESCE(p_exact, TRUE) THEN GREATEST(0, p_wallet)
                  ELSE GREATEST(wallet, p_wallet) END,
    box_keys = CASE WHEN p_box_keys IS NULL THEN box_keys ELSE GREATEST(0, p_box_keys) END,
    boxes_opened = GREATEST(boxes_opened, COALESCE(p_boxes_opened, boxes_opened)),
    owned_balls = CASE WHEN p_owned_balls IS NULL THEN owned_balls
                       ELSE (SELECT COALESCE(jsonb_agg(DISTINCT x), '["shahab"]'::jsonb)
                             FROM jsonb_array_elements_text(owned_balls || p_owned_balls) x) END,
    last_seen_at = NOW()
  WHERE id = rec.id RETURNING * INTO rec;

  RETURN jsonb_build_object('player', public._nt_player_json(rec));
END;
$$;

-- ۰-۲) باز کردن جعبهٔ سرور-محور (هزینه یک‌بار کم می‌شود، کلید واقعاً کم می‌شود)
CREATE OR REPLACE FUNCTION public.nt_box_open_paid(p_token TEXT, p_tier TEXT DEFAULT 'bronze')
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  cfg public.nt_box_pay;
  box public.nt_boxes;
  out_json JSONB;
BEGIN
  SELECT * INTO cfg FROM public.nt_box_pay WHERE id = 1;
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF cfg.id IS NULL THEN cfg.mode := 'key'; cfg.diamond_cost := 40; END IF;

  SELECT * INTO box FROM public.nt_boxes WHERE tier = p_tier AND enabled;
  IF box.tier IS NULL THEN RETURN jsonb_build_object('error', 'جعبه پیدا نشد یا خاموش است'); END IF;

  IF cfg.mode = 'key' THEN
    IF rec.box_keys < box.key_cost THEN RETURN jsonb_build_object('error', 'کلید کافی نداری'); END IF;
  ELSIF cfg.mode = 'diamonds' THEN
    IF rec.wallet < cfg.diamond_cost THEN RETURN jsonb_build_object('error', 'الماس کافی نداری'); END IF;
  ELSE
    IF rec.coins < box.coin_cost THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;
  END IF;

  -- nt_box_open خودش هزینه و جایزه را با روش انتخابی سازنده اعمال می‌کند
  out_json := public.nt_box_open(p_token, p_tier);
  RETURN out_json;
END;
$$;

-- ۰-۳) شمارش کلید بعد از هر بازکردن (اطمینان دوباره: هرگز منفی نشود)
CREATE OR REPLACE FUNCTION public.nt_box_keys_fix(p_token TEXT)
RETURNS JSONB LANGUAGE sql SECURITY DEFINER SET search_path = public, extensions AS $$
  UPDATE public.nt_players SET box_keys = GREATEST(0, box_keys)
  WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''))
  RETURNING jsonb_build_object('boxKeys', box_keys);
$$;

-- ============================================================================
-- ۱) قیمت سکهٔ توپ‌ها — سازنده از پنل، بازیکن در فروشگاه همین عدد را می‌بیند
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.nt_ball_prices (
  ball_id     TEXT PRIMARY KEY,
  coin_price  BIGINT NOT NULL DEFAULT 0,
  enabled     BOOLEAN NOT NULL DEFAULT TRUE,   -- FALSE = نمایش در فروشگاه اما غیرقابل خرید
  updated_by  TEXT NOT NULL DEFAULT 'creator',
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE public.nt_ball_prices ENABLE ROW LEVEL SECURITY;

-- مقدار اولیه از کاتالوگ ۵۰ توپ (اگر ردیفی از قبل هست، دست نمی‌خورد)
INSERT INTO public.nt_ball_prices (ball_id, coin_price)
SELECT key, (value)::bigint FROM jsonb_each_text(public._nt_coin_catalog())
ON CONFLICT (ball_id) DO NOTHING;

CREATE OR REPLACE FUNCTION public.nt_ball_prices_json()
RETURNS JSONB LANGUAGE sql STABLE AS $$
  SELECT COALESCE(jsonb_object_agg(ball_id, coin_price), '{}'::jsonb) FROM public.nt_ball_prices;
$$;

-- ★ قیمت نهایی: اول تنظیم دستیِ جدول، بعد توپ‌های زندهٔ سرور، بعد کاتالوگ پیش‌فرض
CREATE OR REPLACE FUNCTION public._nt_coin_price(p_id TEXT)
RETURNS BIGINT LANGUAGE plpgsql STABLE AS $$
DECLARE
  live JSONB := public._nt_live();
  cat  JSONB := public._nt_coin_catalog();
  ball JSONB;
  override_price BIGINT;
  base BIGINT;
  disc INTEGER := COALESCE((public._nt_economy()->>'dealDiscountPercent')::integer, 25);
BEGIN
  SELECT coin_price INTO override_price FROM public.nt_ball_prices WHERE ball_id = p_id;
  IF override_price IS NOT NULL THEN
    base := GREATEST(0, override_price);
  ELSE
    SELECT elem INTO ball
    FROM jsonb_array_elements(COALESCE(live->'balls', '[]'::jsonb)) elem
    WHERE elem->>'id' = p_id LIMIT 1;
    IF ball IS NOT NULL THEN
      base := GREATEST(0, COALESCE((ball->>'coinPrice')::bigint, (ball->>'price')::bigint * 5, 500));
    ELSIF cat ? p_id THEN
      base := GREATEST(0, (cat->>p_id)::bigint);
    ELSE
      RETURN NULL;
    END IF;
  END IF;
  IF base = 0 THEN RETURN 0; END IF;
  IF p_id = public._nt_daily_deal_skin() AND disc > 0 THEN
    RETURN floor(base * (100 - disc) / 100.0)::bigint;
  END IF;
  RETURN base;
END;
$$;

CREATE OR REPLACE FUNCTION public._nt_ball_buyable(p_id TEXT)
RETURNS BOOLEAN LANGUAGE sql STABLE AS $$
  SELECT COALESCE((SELECT enabled FROM public.nt_ball_prices WHERE ball_id = p_id), TRUE);
$$;

-- سازنده: تغییر قیمت یک توپ یا همهٔ توپ‌ها با یک آرایهٔ JSON
CREATE OR REPLACE FUNCTION public.nt_set_ball_price(p_ball_id TEXT, p_coin_price BIGINT, p_enabled BOOLEAN DEFAULT TRUE)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
BEGIN
  INSERT INTO public.nt_ball_prices (ball_id, coin_price, enabled, updated_at)
  VALUES (p_ball_id, GREATEST(0, p_coin_price), COALESCE(p_enabled, TRUE), NOW())
  ON CONFLICT (ball_id) DO UPDATE
    SET coin_price = GREATEST(0, EXCLUDED.coin_price), enabled = EXCLUDED.enabled, updated_at = NOW();
  RETURN jsonb_build_object('ok', TRUE, 'ballId', p_ball_id, 'coinPrice', GREATEST(0, p_coin_price));
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_set_ball_prices(p_prices JSONB)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE entry RECORD; n INTEGER := 0;
BEGIN
  FOR entry IN SELECT key, value FROM jsonb_each_text(COALESCE(p_prices, '{}'::jsonb)) LOOP
    INSERT INTO public.nt_ball_prices (ball_id, coin_price, updated_at)
    VALUES (entry.key, GREATEST(0, entry.value::bigint), NOW())
    ON CONFLICT (ball_id) DO UPDATE SET coin_price = GREATEST(0, EXCLUDED.coin_price), updated_at = NOW();
    n := n + 1;
  END LOOP;
  RETURN jsonb_build_object('ok', TRUE, 'updated', n);
END;
$$;

-- ============================================================================
-- ۲) جعبه‌های شانس — قیمت/کلید/شانس/فعال‌بودن به‌صورت جدول (قابل ویرایش زنده)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.nt_boxes (
  tier        TEXT PRIMARY KEY,                -- bronze | silver | gold | mythic
  name        TEXT NOT NULL,
  coin_cost   BIGINT NOT NULL DEFAULT 0,
  key_cost    INTEGER NOT NULL DEFAULT 1,
  ball_weight INTEGER NOT NULL DEFAULT 8,      -- وزن شانس جایزهٔ توپ
  luck_percent INTEGER NOT NULL DEFAULT 50,    -- v1.8.2: شانس (۱۰..۱۰۰٪) جایزهٔ خوب
  enabled     BOOLEAN NOT NULL DEFAULT TRUE,
  sort_order  INTEGER NOT NULL DEFAULT 0,
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE public.nt_boxes ENABLE ROW LEVEL SECURITY;

INSERT INTO public.nt_boxes (tier, name, coin_cost, key_cost, ball_weight, sort_order) VALUES
  ('bronze', 'جعبهٔ برنزی',   600,   1,  6, 1),
  ('silver', 'جعبهٔ نقره‌ای', 1800,  2, 10, 2),
  ('gold',   'جعبهٔ طلایی',   5200,  4, 16, 3),
  ('mythic', 'جعبهٔ اسطوره', 15000,  8, 24, 4)
ON CONFLICT (tier) DO NOTHING;
ALTER TABLE public.nt_boxes ADD COLUMN IF NOT EXISTS luck_percent INTEGER NOT NULL DEFAULT 50;
UPDATE public.nt_boxes SET luck_percent = CASE tier
  WHEN 'bronze' THEN 35 WHEN 'silver' THEN 45 WHEN 'gold' THEN 60 WHEN 'mythic' THEN 80 ELSE luck_percent END
WHERE luck_percent = 50;

CREATE OR REPLACE FUNCTION public.nt_boxes_json()
RETURNS JSONB LANGUAGE sql STABLE AS $$
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'tier', tier, 'name', name, 'coinCost', coin_cost, 'keyCost', key_cost,
    'ballWeight', ball_weight, 'luckPercent', luck_percent, 'enabled', enabled
  ) ORDER BY sort_order), '[]'::jsonb)
  FROM public.nt_boxes WHERE enabled = TRUE;
$$;

-- ★ _nt_live() نسخهٔ ۱.۸.۱: قیمت/کلید/وزن توپِ جعبه‌ها از جدول nt_boxes روی پیلود سوار می‌شود
CREATE OR REPLACE FUNCTION public._nt_live()
RETURNS JSONB LANGUAGE plpgsql STABLE AS $$
DECLARE
  raw JSONB;
  live JSONB;
  src_boxes JSONB;
  boxes_out JSONB := '[]'::jsonb;
  item JSONB;
  drops JSONB;
  d JSONB;
  bx RECORD;
  defaults JSONB := '{
    "v": 19,
    "iapEnabled": false, "buyCoinsEnabled": false, "buyDiamondsEnabled": false,
    "shopEnabled": true, "boxesEnabled": true,
    "economy": {"coinsEnabled":true,"coinsPerMeter":0.05,"coinsPerGem":1,"coinsPerNearMiss":2,"coinsPerStage":40,
      "recordBonus":1.2,"dailyBonus":100,"runsPerKey":4,"metersPerKey":4000,
      "coinsPerDiamond":120,"diamondsPerCoinBundle":25,"boxKeyCoinPrice":900},
    "balls": [], "coinPrices": {}, "tracks": [], "stages": [], "powers": [],
    "trackMinutes": 4, "musicSync": 1.25,
    "customMusic": {"enabled": true, "maxTracks": 6, "maxSeconds": 420, "maxMb": 16},
    "notice": ""
  }'::jsonb;
  def_boxes JSONB := '[
    {"tier":"bronze","name":"جعبهٔ برنزی","coinCost":600,"keyCost":1,"drops":[
      {"reward":{"kind":"coins","min":250,"max":900},"weight":46},
      {"reward":{"kind":"diamonds","min":10,"max":40},"weight":22},
      {"reward":{"kind":"key","count":1},"weight":12},
      {"reward":{"kind":"xp","min":60,"max":180},"weight":14},
      {"reward":{"kind":"ball"},"weight":6}]},
    {"tier":"silver","name":"جعبهٔ نقره‌ای","coinCost":1800,"keyCost":2,"drops":[
      {"reward":{"kind":"coins","min":900,"max":2600},"weight":34},
      {"reward":{"kind":"diamonds","min":40,"max":140},"weight":26},
      {"reward":{"kind":"key","count":1},"weight":10},
      {"reward":{"kind":"diamonds","min":180,"max":420},"weight":8},
      {"reward":{"kind":"xp","min":150,"max":420},"weight":12},
      {"reward":{"kind":"ball"},"weight":10}]},
    {"tier":"gold","name":"جعبهٔ طلایی","coinCost":5200,"keyCost":4,"drops":[
      {"reward":{"kind":"coins","min":2600,"max":7000},"weight":26},
      {"reward":{"kind":"diamonds","min":140,"max":420},"weight":28},
      {"reward":{"kind":"key","count":2},"weight":8},
      {"reward":{"kind":"diamonds","min":600,"max":1400},"weight":8},
      {"reward":{"kind":"xp","min":400,"max":900},"weight":12},
      {"reward":{"kind":"ball"},"weight":16},
      {"reward":{"kind":"key","count":2},"weight":2}]},
    {"tier":"mythic","name":"جعبهٔ اسطوره","coinCost":15000,"keyCost":8,"drops":[
      {"reward":{"kind":"coins","min":7000,"max":20000},"weight":20},
      {"reward":{"kind":"diamonds","min":420,"max":1200},"weight":30},
      {"reward":{"kind":"key","count":4},"weight":6},
      {"reward":{"kind":"diamonds","min":1600,"max":4000},"weight":6},
      {"reward":{"kind":"xp","min":900,"max":2000},"weight":10},
      {"reward":{"kind":"ball"},"weight":24},
      {"reward":{"kind":"key","count":4},"weight":4}]}
  ]'::jsonb;
BEGIN
  SELECT COALESCE(payload, '{}'::jsonb) INTO raw FROM public.nt_live_config WHERE id = 1;
  live := defaults || COALESCE(raw, '{}'::jsonb);
  live := jsonb_set(live, '{economy}', (defaults->'economy') || COALESCE(raw->'economy', '{}'::jsonb));
  live := jsonb_set(live, '{customMusic}', (defaults->'customMusic') || COALESCE(raw->'customMusic', '{}'::jsonb));

  -- ★ قیمت سکهٔ همهٔ توپ‌ها همیشه از جدول nt_ball_prices (پنل سازنده) می‌آید
  live := jsonb_set(live, '{coinPrices}', public.nt_ball_prices_json());

  -- ★ جعبه‌ها: قیمت/کلید/نام/فعال‌بودن و وزن شانس توپ از جدول nt_boxes
  src_boxes := COALESCE(NULLIF(raw->'boxes', 'null'::jsonb), def_boxes);
  FOR item IN SELECT value FROM jsonb_array_elements(src_boxes) LOOP
    SELECT tier, name, coin_cost, key_cost, ball_weight, luck_percent, enabled INTO bx
    FROM public.nt_boxes WHERE tier = item->>'tier';
    IF bx.tier IS NOT NULL THEN
      IF NOT bx.enabled THEN CONTINUE; END IF;
      item := jsonb_set(item, '{name}', to_jsonb(bx.name));
      item := jsonb_set(item, '{coinCost}', to_jsonb(bx.coin_cost));
      item := jsonb_set(item, '{keyCost}', to_jsonb(bx.key_cost));
      item := jsonb_set(item, '{luckPercent}', to_jsonb(bx.luck_percent));
      drops := '[]'::jsonb;
      FOR d IN SELECT value FROM jsonb_array_elements(COALESCE(item->'drops', '[]'::jsonb)) LOOP
        IF d->'reward'->>'kind' = 'ball' THEN
          d := jsonb_set(d, '{weight}', to_jsonb(bx.ball_weight));
        END IF;
        drops := drops || jsonb_build_array(d);
      END LOOP;
      item := jsonb_set(item, '{drops}', drops);
    END IF;
    boxes_out := boxes_out || jsonb_build_array(item);
  END LOOP;
  live := jsonb_set(live, '{boxes}', boxes_out);
  -- ★ ۱.۸.۹: قیمت سکهٔ سپر/آهن‌ربا/قدرت/ارتقا همیشه از جدول nt_shop_prices
  live := jsonb_set(live, '{economy}', (live->'economy') || public._nt_shop_economy());
  RETURN live;
END;
$$;

-- ============================================================================
-- ۲-۲) قیمت سکهٔ سپر / آهن‌ربا / قدرت‌ها / ارتقاها (همه‌جا ارز = سکه)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.nt_shop_prices (
  item_key   TEXT PRIMARY KEY,          -- shield | magnet1..3 | power:slowmo | upgrade:slowmo:1 ...
  coin_price BIGINT NOT NULL DEFAULT 0,
  enabled    BOOLEAN NOT NULL DEFAULT TRUE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE public.nt_shop_prices ENABLE ROW LEVEL SECURITY;
INSERT INTO public.nt_shop_prices (item_key, coin_price) VALUES
  ('shield', 4200),
  ('magnet1', 8000), ('magnet2', 18000), ('magnet3', 34000),
  ('power:slowmo', 6000), ('power:doubleGem', 7200), ('power:nitro', 8800), ('power:shockwave', 9600), ('power:ghost', 11000),
  ('upgrade:slowmo:1', 5200), ('upgrade:slowmo:2', 12000), ('upgrade:slowmo:3', 24000),
  ('upgrade:doubleGem:1', 6000), ('upgrade:doubleGem:2', 14000), ('upgrade:doubleGem:3', 28000),
  ('upgrade:nitro:1', 7000), ('upgrade:nitro:2', 16000), ('upgrade:nitro:3', 32000),
  ('upgrade:ghost:1', 6600), ('upgrade:ghost:2', 15000), ('upgrade:ghost:3', 30000)
ON CONFLICT (item_key) DO NOTHING;

CREATE OR REPLACE FUNCTION public.nt_shop_prices_json()
RETURNS JSONB LANGUAGE sql STABLE AS $$
  SELECT COALESCE(jsonb_object_agg(item_key, coin_price), '{}'::jsonb) FROM public.nt_shop_prices WHERE enabled;
$$;

CREATE OR REPLACE FUNCTION public.nt_set_shop_price(p_item TEXT, p_coin_price BIGINT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  INSERT INTO public.nt_shop_prices (item_key, coin_price, updated_at)
  VALUES (p_item, GREATEST(0, p_coin_price), NOW())
  ON CONFLICT (item_key) DO UPDATE SET coin_price = GREATEST(0, EXCLUDED.coin_price), updated_at = NOW();
  RETURN jsonb_build_object('ok', TRUE, 'item', p_item, 'coinPrice', GREATEST(0, p_coin_price));
END;
$$;

-- ============================================================================
-- ۳) گزارش باز شدن جعبه‌ها (برای پنل مدیریت: کدام جعبه، چقدر جایزه)
-- ============================================================================
CREATE INDEX IF NOT EXISTS nt_lucky_boxes_tier_idx ON public.nt_lucky_boxes (tier, created_at DESC);

CREATE OR REPLACE FUNCTION public.nt_box_stats()
RETURNS JSONB LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT COALESCE(jsonb_agg(row ORDER BY row->>'tier'), '[]'::jsonb) FROM (
    SELECT jsonb_build_object(
      'tier', tier,
      'opens', count(*),
      'paidWithKey', count(*) FILTER (WHERE paid_with = 'key'),
      'paidWithCoins', count(*) FILTER (WHERE paid_with = 'coins'),
      'coinsIn', COALESCE(sum(cost_coins), 0),
      'ballsWon', count(*) FILTER (WHERE prize_skin IS NOT NULL),
      'coinsOut', COALESCE(sum(prize_value) FILTER (WHERE prize_kind = 'coins'), 0),
      'diamondsOut', COALESCE(sum(prize_value) FILTER (WHERE prize_kind IN ('diamonds','gems')), 0)
    ) AS row
    FROM public.nt_lucky_boxes GROUP BY tier
  ) s;
$$;

-- ============================================================================
-- ۴) bootstrap نسخهٔ ۱.۸.۱: قیمت‌های سکه و جعبه‌های جدول هم به کلاینت می‌رسد
-- ============================================================================
CREATE OR REPLACE FUNCTION public.nt_bootstrap()
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  cfg public.nt_config;
  rel public.nt_releases;
  econ JSONB := public._nt_economy();
  deal_id TEXT := public._nt_daily_deal_skin();
  active_ch JSONB;
BEGIN
  SELECT * INTO cfg FROM public.nt_config WHERE id = 1;
  SELECT * INTO rel FROM public.nt_releases WHERE active = TRUE ORDER BY version_code DESC LIMIT 1;
  SELECT COALESCE(jsonb_agg(elem), '[]'::jsonb) INTO active_ch
  FROM jsonb_array_elements(COALESCE(cfg.challenges_json, '[]'::jsonb)) elem
  WHERE COALESCE((elem->>'active')::boolean, TRUE) = TRUE;

  RETURN jsonb_build_object(
    'config', jsonb_build_object(
      'gameTitle', COALESCE(cfg.game_title, 'نورتاز'),
      'studio', COALESCE(cfg.studio, 'REZASHELBI'),
      'maintenanceMode', COALESCE(cfg.maintenance_mode, FALSE),
      'maintenanceText', COALESCE(cfg.maintenance_text, ''),
      'welcomeGemsBonus', COALESCE(cfg.welcome_gems_bonus, 50),
      'welcomeCoinsBonus', COALESCE(cfg.welcome_coins_bonus, 500),
      'motd', COALESCE(cfg.motd, ''),
      'minVersion', COALESCE(cfg.min_version, '1.7.3'),
      'minVersionCode', COALESCE(cfg.min_version_code, 0),
      'forceUpdateUrl', COALESCE(cfg.force_update_url, ''),
      'forceUpdateText', COALESCE(cfg.force_update_text, '')
    ),
    'economy', econ,
    'gameplay', public._nt_gameplay(),
    'challenges', active_ch,
    'live', public._nt_live(),
    'coinCatalog', public._nt_coin_catalog(),
    'ballPrices', public.nt_ball_prices_json(),        -- ★ قیمت سکهٔ همهٔ توپ‌ها
    'shopPrices', public.nt_shop_prices_json(),        -- ★ قیمت سکهٔ سپر/آهن‌ربا/قدرت‌ها/ارتقاها
    'store', public.nt_store_json(),                   -- ★ قیمت تومانی بسته‌های سکه/الماس + تخفیف
    'payment', (SELECT jsonb_build_object('enabled',enabled,'mode',mode,'gateway',gateway,'linkTemplate',link_template,
                   'merchantId','','callbackUrl',callback_url,'iapStore',iap_store,'iapProductPrefix',iap_product_prefix)
                 FROM public.nt_payment_config WHERE id = 1),
    'keys', (SELECT jsonb_build_object('purchasable',purchasable,'diamondPrice',diamond_price) FROM public.nt_key_config WHERE id = 1),
    'boxPay', (SELECT jsonb_build_object('mode',mode,'diamondCost',diamond_cost) FROM public.nt_box_pay WHERE id = 1),
    'account', jsonb_build_object('passwordLogin', TRUE),
    'boxes', public.nt_boxes_json(),                   -- ★ قیمت/کلید جعبه‌ها
    'season', jsonb_build_object('weekKey', public._nt_week_key(), 'resetsAt', public._nt_next_week_iso(), 'prizes', econ->'weeklyPrizes'),
    'dailyDeal', jsonb_build_object('skinId', deal_id, 'discountPercent', COALESCE((econ->>'dealDiscountPercent')::integer, 25), 'price', COALESCE(public._nt_skin_price(deal_id), 0)),
    'release', CASE WHEN rel.id IS NULL THEN NULL ELSE jsonb_build_object(
      'versionCode', rel.version_code, 'versionName', rel.version_name, 'notes', rel.notes, 'required', rel.required,
      'fileName', rel.file_name, 'downloadUrl', rel.download_url, 'sizeBytes', rel.size_bytes, 'sha256', rel.sha256,
      'publishedAt', to_char(rel.published_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')) END,
    'serverTime', to_char(NOW() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')
  );
END;
$$;

-- ============================================================================
-- ۵) خرید توپ فقط وقتی سازنده غیرفعالش نکرده باشد (nt_shop_buy نسخهٔ ۱.۸.۱)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.nt_shop_buy(p_token TEXT, p_item TEXT, p_skin_id TEXT DEFAULT NULL)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  live JSONB := public._nt_live();
  eco  JSONB := COALESCE(live->'economy', '{}'::jsonb);
  price INTEGER;
  cprice BIGINT;
  mag_prices INTEGER[] := ARRAY[400, 1000, 2000];
  cost BIGINT;
  gain BIGINT;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;

  IF p_item = 'skin' THEN
    IF NOT public._nt_ball_buyable(p_skin_id) THEN
      RETURN jsonb_build_object('error', 'این توپ فعلاً در فروشگاه غیرفعال است');
    END IF;
    cprice := public._nt_coin_price(p_skin_id);
    IF cprice IS NULL THEN
      price := public._nt_skin_price(p_skin_id);
      IF price IS NULL THEN RETURN jsonb_build_object('error', 'توپ پیدا نشد'); END IF;
      IF rec.owned_balls ? p_skin_id THEN
        UPDATE public.nt_players SET selected_ball = p_skin_id, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
        RETURN jsonb_build_object('player', public._nt_player_json(rec));
      END IF;
      IF rec.wallet < price THEN RETURN jsonb_build_object('error', 'الماس کافی نداری'); END IF;
      UPDATE public.nt_players SET wallet = wallet - price, owned_balls = owned_balls || to_jsonb(p_skin_id),
        selected_ball = p_skin_id, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
      INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason)
      VALUES (rec.id, 'diamonds', -price, 'ball:' || p_skin_id);
      RETURN jsonb_build_object('player', public._nt_player_json(rec));
    END IF;
    IF rec.owned_balls ? p_skin_id THEN
      UPDATE public.nt_players SET selected_ball = p_skin_id, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
      RETURN jsonb_build_object('player', public._nt_player_json(rec));
    END IF;
    IF rec.coins < cprice THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;
    UPDATE public.nt_players SET coins = coins - cprice, owned_balls = owned_balls || to_jsonb(p_skin_id),
      selected_ball = p_skin_id, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason)
    VALUES (rec.id, 'coins', -cprice, 'ball:' || p_skin_id);
    RETURN jsonb_build_object('player', public._nt_player_json(rec));

  ELSIF p_item = 'shield' THEN
    price := COALESCE((public._nt_economy()->>'shieldPrice')::integer, 200);
    IF rec.wallet < price THEN RETURN jsonb_build_object('error', 'الماس کافی نداری'); END IF;
    UPDATE public.nt_players SET wallet = wallet - price, start_shields = start_shields + 1, last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'diamonds', -price, 'shield');
    RETURN jsonb_build_object('player', public._nt_player_json(rec));

  ELSIF p_item = 'magnet' THEN
    IF rec.magnet_level >= 3 THEN RETURN jsonb_build_object('error', 'حداکثر سطح'); END IF;
    price := COALESCE((public._nt_economy()->'magnetPrices'->>rec.magnet_level)::integer, mag_prices[rec.magnet_level + 1]);
    IF rec.wallet < price THEN RETURN jsonb_build_object('error', 'الماس کافی نداری'); END IF;
    UPDATE public.nt_players SET wallet = wallet - price, magnet_level = magnet_level + 1, last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'diamonds', -price, 'magnet');
    RETURN jsonb_build_object('player', public._nt_player_json(rec));

  ELSIF p_item = 'boxKey' THEN
    cost := GREATEST(1, COALESCE((eco->>'boxKeyCoinPrice')::bigint, 900));
    IF rec.coins < cost THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;
    UPDATE public.nt_players SET coins = coins - cost, box_keys = LEAST(999, box_keys + 1), last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'coins', -cost, 'boxKey');
    RETURN jsonb_build_object('player', public._nt_player_json(rec));

  ELSIF p_item IN ('coinBundle', 'diamondBundle', 'iap') THEN
    IF COALESCE((live->>'iapEnabled')::boolean, FALSE) = FALSE THEN
      RETURN jsonb_build_object('error', 'خرید با پول واقعی فعلاً خاموش است');
    END IF;
    IF p_item = 'coinBundle' AND COALESCE((live->>'buyCoinsEnabled')::boolean, FALSE) = FALSE THEN
      RETURN jsonb_build_object('error', 'فروش سکه خاموش است');
    END IF;
    cost := GREATEST(1, COALESCE((eco->>'coinsPerDiamond')::bigint, 120));
    gain := GREATEST(1, COALESCE((eco->>'diamondsPerCoinBundle')::bigint, 25)) * 40;
    IF rec.wallet < cost THEN RETURN jsonb_build_object('error', 'الماس کافی نداری'); END IF;
    UPDATE public.nt_players SET wallet = wallet - cost, coins = coins + gain, total_coins = total_coins + gain,
      last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'coins', gain, 'bundle');
    RETURN jsonb_build_object('player', public._nt_player_json(rec));
  END IF;

  RETURN jsonb_build_object('error', 'آیتم نامعتبر');
END;
$$;

-- ============================================================================
-- ۶) دسترسی‌ها (فقط service_role) + ریفرش کش PostgREST
-- ============================================================================
REVOKE ALL ON TABLE public.nt_ball_prices, public.nt_boxes, public.nt_shop_prices FROM PUBLIC, anon, authenticated;
GRANT ALL ON TABLE public.nt_ball_prices, public.nt_boxes, public.nt_shop_prices TO service_role;
GRANT EXECUTE ON FUNCTION public.nt_shop_prices_json() TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.nt_set_shop_price(TEXT, BIGINT) TO service_role;
REVOKE ALL ON TABLE public.nt_bundles, public.nt_store_config FROM PUBLIC, anon, authenticated;
GRANT ALL ON TABLE public.nt_bundles, public.nt_store_config TO service_role;
GRANT EXECUTE ON FUNCTION public.nt_store_json() TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.nt_set_bundle(TEXT, TEXT, BIGINT, BIGINT, BOOLEAN) TO service_role;
GRANT EXECUTE ON FUNCTION public.nt_set_store(BOOLEAN, BOOLEAN, BOOLEAN, INTEGER) TO service_role;
REVOKE ALL ON TABLE public.nt_payment_config, public.nt_key_config, public.nt_store_orders FROM PUBLIC, anon, authenticated;
GRANT ALL ON TABLE public.nt_payment_config, public.nt_key_config, public.nt_store_orders TO service_role;
GRANT EXECUTE ON FUNCTION public.nt_store_order(TEXT, TEXT, TEXT, BIGINT, BIGINT, TEXT) TO anon, authenticated, service_role;
-- تأیید پرداخت فقط با service_role (یا از سمت درگاه با کلید محرمانه)
GRANT EXECUTE ON FUNCTION public.nt_store_verify(TEXT, TEXT, TEXT, TEXT) TO service_role;
GRANT EXECUTE ON FUNCTION public.nt_buy_key(TEXT) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.nt_register_password(TEXT, TEXT) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.nt_login(TEXT, TEXT) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.nt_set_password(TEXT, TEXT) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.nt_set_coin_earning(BOOLEAN) TO service_role;
GRANT EXECUTE ON FUNCTION public.nt_set_coin_rates(NUMERIC, NUMERIC, NUMERIC, NUMERIC, NUMERIC, NUMERIC) TO service_role;
REVOKE ALL ON TABLE public.nt_error_logs FROM PUBLIC, anon, authenticated;
GRANT ALL ON TABLE public.nt_error_logs TO service_role;
GRANT USAGE, SELECT ON SEQUENCE public.nt_error_logs_id_seq TO service_role;
GRANT EXECUTE ON FUNCTION public.nt_report_error(TEXT, TEXT, TEXT, TEXT) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.nt_error_logs(INTEGER) TO service_role;
GRANT EXECUTE ON FUNCTION public.nt_buy_shield_coins(TEXT) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.nt_buy_magnet_coins(TEXT) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.nt_buy_power_coins(TEXT, TEXT, BOOLEAN) TO anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.nt_ball_prices_json() TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.nt_boxes_json() TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.nt_box_stats() TO service_role;
GRANT EXECUTE ON FUNCTION public.nt_set_ball_price(TEXT, BIGINT, BOOLEAN) TO service_role;
GRANT EXECUTE ON FUNCTION public.nt_set_ball_prices(JSONB) TO service_role;
GRANT EXECUTE ON FUNCTION public._nt_ball_buyable(TEXT) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public._nt_coin_price(TEXT) TO anon, authenticated, service_role;
-- اگر نسخهٔ ۲۱ پارامتری nt_run_finish هنوز ساخته نشده باشد (فایل ۱.۸.۰ اجرا نشده)،
-- این GRANT نباید کل فایل را با خطا متوقف کند.
DO $$ BEGIN
  EXECUTE 'GRANT EXECUTE ON FUNCTION public.nt_run_finish(TEXT,TEXT,TEXT,INTEGER,BOOLEAN,INTEGER,BOOLEAN,INTEGER,INTEGER,INTEGER,INTEGER,INTEGER,INTEGER,INTEGER,INTEGER,INTEGER,INTEGER,INTEGER,INTEGER,TEXT,INTEGER) TO anon, authenticated, service_role';
EXCEPTION WHEN undefined_function THEN NULL; END $$;
GRANT EXECUTE ON FUNCTION public.nt_shop_buy(TEXT,TEXT,TEXT) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.nt_bootstrap() TO anon, authenticated, service_role;
DO $$ BEGIN
  EXECUTE 'GRANT EXECUTE ON FUNCTION public.nt_box_open(TEXT,TEXT) TO anon, authenticated, service_role';
EXCEPTION WHEN undefined_function THEN NULL; END $$;

-- (reload در انتهای فایل انجام می‌شود)

-- ============================================================================
-- ۷) تست سریع (اختیاری)
--   SELECT public._nt_coin_price('zeus');                      -- قیمت فعلی زئوس
--   SELECT public.nt_set_ball_price('zeus', 42000);            -- تغییر زنده از پنل
--   SELECT public._nt_coin_price('zeus');                      -- باید 42000 شود
--   SELECT public._nt_live()->'boxes'->0->>'coinCost';          -- قیمت جعبهٔ برنزی از جدول
--   SELECT public.nt_box_stats();                               -- گزارش باز شدن جعبه‌ها
-- ============================================================================

-- ============================================================================
--  ۹) نورتاز ۱.۸.۹ — تعمیر اساسی «سکه ثبت نمی‌شود / کم نمی‌شود»
--
--  ★ ریشهٔ مشکل در ۱.۸.۸ (همه این‌جا بسته شده):
--    ۱) nt_run_finish اصلاً سکه ثبت نمی‌کرد؛ سکه فقط روی گوشی بود و با nt_sync_wallet
--       «کپی» می‌شد. اگر از فایل‌های قبلی یک نسخهٔ دیگر از همین تابع مانده بود
--       (overload)، PostgREST خطای PGRST203 می‌داد و هیچ‌چیز ذخیره نمی‌شد.
--    ۲) nt_shop_buy برای سپر و آهن‌ربا «الماس» کم می‌کرد (نه سکه) و قدرت/ارتقا را
--       اصلاً نمی‌شناخت ⇒ خرید فقط روی گوشی انجام می‌شد و سرور خبر نداشت.
--    ۳) کلید جعبه در بازی با الماس نمایش داده می‌شد ولی سرور ۹۰۰ سکه کم می‌کرد.
--    ۴) nt_box_open_paid روش پرداخت سازنده (کلید/الماس/سکه) را نادیده می‌گرفت.
--    ۵) هش رمز با دو نمک متفاوت ساخته می‌شد ⇒ ورود با رمز هیچ‌وقت موفق نمی‌شد.
--    ۶) توابع مدیریتی (nt_admin_set_wallet و ...) برای همه (anon) باز بودند.
--
--  ★ مدل جدید: سرور مرجع سکه/الماس/کلید است.
--    - پایان بازی: nt_run_finish سکه را (با سقف ضدتقلب) واریز می‌کند، فقط یک‌بار.
--    - خرید: nt_shop_buy همه‌چیز را با سکه حساب می‌کند (کلید جعبه با الماس).
--    - جعبه: nt_box_open هزینه را دقیقاً یک‌بار و با روش انتخابی سازنده کم می‌کند.
--    - nt_sync_wallet فقط «یک‌بار» موجودی گوشی‌های قدیمی را به سرور منتقل می‌کند.
-- ============================================================================

DO $$ BEGIN PERFORM public._nt_drop_overloads(ARRAY[
  'nt_run_finish', 'nt_shop_buy', 'nt_box_open', 'nt_box_open_paid', 'nt_sync_wallet',
  '_nt_hash_password', '_nt_password_ok', 'nt_login', 'nt_set_password', 'nt_register_password',
  'nt_admin_reset_password', 'nt_admin_set_wallet', '_nt_player_json'
]); END $$;

-- ۹-۱) ستون‌های جدید (بی‌خطر؛ داده‌ای پاک نمی‌شود)
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS wallet_migrated    BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS last_bonus_at      TIMESTAMPTZ;
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS login_fails        INTEGER NOT NULL DEFAULT 0;
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS login_locked_until TIMESTAMPTZ;
CREATE INDEX IF NOT EXISTS nt_run_sessions_client_idx ON public.nt_run_sessions (player_id, client_run_id) WHERE client_run_id <> '';

-- ۹-۲) JSON بازیکن (+ walletMigrated تا بازی بداند موجودی سرور مرجع است)
CREATE OR REPLACE FUNCTION public._nt_player_json(p public.nt_players)
RETURNS JSONB LANGUAGE sql STABLE AS $$
  SELECT jsonb_build_object(
    'uid', p.uid,
    'username', p.username,
    'playerName', p.player_name,
    'avatarIcon', p.avatar_icon,
    'avatarImage', p.avatar_image,
    'level', p.level,
    'xp', p.xp,
    'wallet', p.wallet,
    'coins', COALESCE(p.coins, 0),
    'totalCoins', COALESCE(p.total_coins, 0),
    'boxKeys', COALESCE(p.box_keys, 0),
    'boxesOpened', COALESCE(p.boxes_opened, 0),
    'walletMigrated', COALESCE(p.wallet_migrated, FALSE),
    'hasPassword', COALESCE(p.password_hash, '') <> '',
    'best', p.best_score,
    'weeklyBest', CASE WHEN p.weekly_key = public._nt_week_key() THEN p.weekly_best ELSE 0 END,
    'bestMeters', p.best_meters,
    'bestStage', p.best_stage,
    'campaignStage', p.campaign_stage,
    'totalStars', p.total_stars,
    'totalGames', p.total_games,
    'totalGems', p.total_gems,
    'totalDistanceMeters', p.total_meters,
    'totalWallsDodged', p.total_near,
    'totalJumps', p.total_jumps,
    'totalLaneChanges', p.total_lane_changes,
    'playSeconds', p.play_seconds,
    'selectedBall', p.selected_ball,
    'ownedBalls', p.owned_balls,
    'unlockedBallsCount', jsonb_array_length(p.owned_balls),
    'startShields', p.start_shields,
    'magnetLevel', p.magnet_level,
    'powerStock', COALESCE(p.power_stock, '{}'::jsonb),
    'powerLevels', COALESCE(p.power_levels, '{}'::jsonb),
    'quality', p.quality,
    'control', p.control,
    'appVersion', p.app_version,
    'appVersionCode', COALESCE(p.app_version_code, 0),
    'appChannel', COALESCE(p.app_channel, 'direct'),
    'edition', p.edition,
    'banned', p.banned,
    'banReason', p.ban_reason,
    'pendingGiftGems', p.pending_gift_gems,
    'cheatFlags', p.cheat_flags,
    'lastCheatReason', p.last_cheat_reason,
    'createdAt', to_char(p.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
    'lastSeenAt', to_char(p.last_seen_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')
  );
$$;

-- ۹-۲-۲) ★ قیمت‌هایی که بازی «نشان می‌دهد» = قیمت‌هایی که سرور «کم می‌کند»
--        (قبلاً بازی قیمت پیش‌فرض خودش را نشان می‌داد و سرور از جدول nt_shop_prices کم می‌کرد)
--        این تابع داخل _nt_live() روی economy سوار می‌شود؛ جدول nt_shop_prices تنها مرجع است.
CREATE OR REPLACE FUNCTION public._nt_shop_economy()
RETURNS JSONB LANGUAGE sql STABLE AS $$
  WITH p AS (SELECT public.nt_shop_prices_json() AS j)
  SELECT jsonb_build_object(
    'shieldCoinPrice', COALESCE((j->>'shield')::bigint, 4200),
    'magnetCoinPrices', jsonb_build_array(
      COALESCE((j->>'magnet1')::bigint, 8000), COALESCE((j->>'magnet2')::bigint, 18000), COALESCE((j->>'magnet3')::bigint, 34000)),
    'powerCoinPrices', jsonb_build_object(
      'slowmo',    COALESCE((j->>'power:slowmo')::bigint, 6000),
      'doubleGem', COALESCE((j->>'power:doubleGem')::bigint, 6000),
      'nitro',     COALESCE((j->>'power:nitro')::bigint, 6000),
      'shockwave', COALESCE((j->>'power:shockwave')::bigint, 6000),
      'ghost',     COALESCE((j->>'power:ghost')::bigint, 6000)),
    'upgradeCoinPrices', jsonb_build_object(
      'slowmo',    jsonb_build_array(COALESCE((j->>'upgrade:slowmo:1')::bigint, 6000),    COALESCE((j->>'upgrade:slowmo:2')::bigint, 12000),    COALESCE((j->>'upgrade:slowmo:3')::bigint, 18000)),
      'doubleGem', jsonb_build_array(COALESCE((j->>'upgrade:doubleGem:1')::bigint, 6000), COALESCE((j->>'upgrade:doubleGem:2')::bigint, 12000), COALESCE((j->>'upgrade:doubleGem:3')::bigint, 18000)),
      'nitro',     jsonb_build_array(COALESCE((j->>'upgrade:nitro:1')::bigint, 6000),     COALESCE((j->>'upgrade:nitro:2')::bigint, 12000),     COALESCE((j->>'upgrade:nitro:3')::bigint, 18000)),
      'ghost',     jsonb_build_array(COALESCE((j->>'upgrade:ghost:1')::bigint, 6000),     COALESCE((j->>'upgrade:ghost:2')::bigint, 12000),     COALESCE((j->>'upgrade:ghost:3')::bigint, 18000)))
  ) FROM p;
$$;

-- ۹-۳) سکهٔ خوش‌آمد بازیکن تازه (nt_config.welcome_coins_bonus) — قبلاً هیچ‌جا واریز نمی‌شد
CREATE OR REPLACE FUNCTION public._nt_player_welcome()
RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE bonus INTEGER;
BEGIN
  SELECT COALESCE(welcome_coins_bonus, 0) INTO bonus FROM public.nt_config WHERE id = 1;
  IF COALESCE(bonus, 0) > 0 AND COALESCE(NEW.coins, 0) = 0 THEN
    NEW.coins := bonus;
    NEW.total_coins := GREATEST(COALESCE(NEW.total_coins, 0), bonus);
  END IF;
  RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS nt_players_welcome ON public.nt_players;
CREATE TRIGGER nt_players_welcome BEFORE INSERT ON public.nt_players
  FOR EACH ROW EXECUTE FUNCTION public._nt_player_welcome();

-- ۹-۴) ویرایش دستی سازنده از پنل (کلید service_role) همیشه «مرجع» است:
--      اگر سازنده سکه/الماس/کلید کسی را عوض کند، گوشی دیگر نمی‌تواند مقدار قدیمی را برگرداند.
CREATE OR REPLACE FUNCTION public._nt_player_admin_edit()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF current_user = 'service_role' AND (
       NEW.coins IS DISTINCT FROM OLD.coins OR NEW.wallet IS DISTINCT FROM OLD.wallet OR NEW.box_keys IS DISTINCT FROM OLD.box_keys
     ) THEN
    NEW.wallet_migrated := TRUE;
  END IF;
  RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS nt_players_admin_edit ON public.nt_players;
CREATE TRIGGER nt_players_admin_edit BEFORE UPDATE ON public.nt_players
  FOR EACH ROW EXECUTE FUNCTION public._nt_player_admin_edit();

-- ۹-۵) ★ پایان بازی: امتیاز + الماس + «سکه» + کلید، همه یک‌جا و فقط یک‌بار
--      p_client_run_id : شناسهٔ یکتای همان بازی روی گوشی ⇒ ارسال دوباره = بدون واریز دوباره
--      p_coins         : سکه‌ای که بازی حساب کرده (سرور با فرمول خودش سقف می‌گذارد)
--                        NULL = نسخهٔ قدیمی بازی ⇒ سرور خودش حساب می‌کند
--      p_settled       : TRUE = جایزهٔ این بازی قبلاً در موجودی منتقل‌شده حساب شده (فقط آمار ثبت شود)
CREATE OR REPLACE FUNCTION public.nt_run_finish(
  p_token TEXT,
  p_run_id TEXT DEFAULT '',
  p_mode TEXT DEFAULT 'endless',
  p_stage_num INTEGER DEFAULT 1,
  p_stage_cleared BOOLEAN DEFAULT FALSE,
  p_stars_earned INTEGER DEFAULT 0,
  p_shield_used BOOLEAN DEFAULT FALSE,
  p_score INTEGER DEFAULT 0,
  p_meters INTEGER DEFAULT 0,
  p_gems INTEGER DEFAULT 0,
  p_near_misses INTEGER DEFAULT 0,
  p_jumps INTEGER DEFAULT 0,
  p_lane_changes INTEGER DEFAULT 0,
  p_boosts INTEGER DEFAULT 0,
  p_wall_smashes INTEGER DEFAULT 0,
  p_ghost_phases INTEGER DEFAULT 0,
  p_shockwave_clears INTEGER DEFAULT 0,
  p_stage INTEGER DEFAULT 1,
  p_seconds INTEGER DEFAULT 0,
  p_client_run_id TEXT DEFAULT '',
  p_coins INTEGER DEFAULT NULL,
  p_keys INTEGER DEFAULT 0,
  p_settled BOOLEAN DEFAULT FALSE
)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  sess public.nt_run_sessions;
  dup public.nt_run_sessions;
  eco JSONB := COALESCE(public._nt_live()->'economy', '{}'::jsonb);
  wall_sec DOUBLE PRECISION := NULL;
  eff_sec INTEGER := GREATEST(1, COALESCE(p_seconds, 0));
  max_m INTEGER := ceil(eff_sec * LEAST(135.0, 28.0 + eff_sec * 1.15) * 1.24 * 1.18 + 65)::integer;
  comp_stage INTEGER := floor(GREATEST(0, p_meters) / 450.0)::integer + 1;
  exp_score INTEGER := p_meters + p_gems * 5 + p_near_misses * 20 + p_boosts * 15 + COALESCE(p_wall_smashes, 0) * 25 + COALESCE(p_ghost_phases, 0) * 30 + COALESCE(p_shockwave_clears, 0) * 20;
  reason TEXT := '';
  auth_score INTEGER;
  xp_gain INTEGER;
  gems_add INTEGER;
  wk TEXT := public._nt_week_key();
  prev_wk INTEGER;
  m TEXT := CASE WHEN p_mode IN ('endless','stage','practice') THEN p_mode ELSE 'endless' END;
  next_camp INTEGER;
  next_stars INTEGER;
  crid TEXT := left(COALESCE(p_client_run_id, ''), 80);
  settled BOOLEAN := COALESCE(p_settled, FALSE);
  coins_on BOOLEAN := COALESCE((eco->>'coinsEnabled')::boolean, TRUE);
  base_coins NUMERIC := 0;
  daily_bonus INTEGER := 0;
  bonus_ok BOOLEAN := FALSE;
  used_bonus BOOLEAN := FALSE;
  coin_cap INTEGER := 0;
  coins_add INTEGER := 0;
  key_cap INTEGER := 0;
  keys_add INTEGER := 0;
BEGIN
  -- قفل ردیف بازیکن: دو درخواست هم‌زمانِ یک بازی هرگز دوبار واریز نمی‌کنند
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, '')) FOR UPDATE;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;

  -- همین بازی قبلاً ثبت شده؟ ⇒ «پذیرفته‌شده» برمی‌گردد تا صف گوشی خالی شود، بدون واریز دوباره
  IF crid <> '' THEN
    SELECT * INTO dup FROM public.nt_run_sessions
    WHERE player_id = rec.id AND client_run_id = crid AND finished_at IS NOT NULL LIMIT 1;
    IF dup.id IS NOT NULL THEN
      RETURN jsonb_build_object('accepted', TRUE, 'duplicate', TRUE, 'score', dup.score, 'coinsEarned', 0, 'keysEarned', 0,
                                'player', public._nt_player_json(rec));
    END IF;
  END IF;

  IF COALESCE(p_run_id, '') <> '' THEN
    SELECT * INTO sess FROM public.nt_run_sessions WHERE id = p_run_id AND player_id = rec.id;
    IF sess.id IS NOT NULL THEN
      IF sess.finished_at IS NOT NULL THEN
        -- قبلاً خطای «replay» می‌داد و بازی تا ابد در صف گوشی می‌ماند
        RETURN jsonb_build_object('accepted', TRUE, 'duplicate', TRUE, 'score', sess.score, 'coinsEarned', 0, 'keysEarned', 0,
                                  'player', public._nt_player_json(rec));
      END IF;
      wall_sec := GREATEST(0, extract(epoch FROM (NOW() - sess.started_at)));
    END IF;
  END IF;

  -- ضدتقلب فیزیکی سمت سرور
  IF p_seconds < 0 OR p_seconds > 7200 THEN reason := 'مدت زمان نامعتبر';
  ELSIF p_meters < 0 OR p_gems < 0 OR p_near_misses < 0 OR p_jumps < 0 OR p_boosts < 0 THEN reason := 'مقدار منفی مجاز نیست';
  ELSIF wall_sec IS NOT NULL AND p_seconds > wall_sec + 12 AND p_meters > 180 THEN reason := 'اختلاف زمان با سرور';
  ELSIF p_meters > max_m THEN reason := 'سرعت غیرمجاز';
  ELSIF p_stage > comp_stage + 1 THEN reason := 'عدم تطابق مرحله';
  ELSIF p_gems > ceil(eff_sec * 11.0 + 36) THEN reason := 'تعداد الماس غیرعادی';
  ELSIF p_near_misses > ceil(eff_sec * 6.0 + 10) THEN reason := 'جاخالی غیرعادی';
  ELSIF p_jumps > ceil(eff_sec * 1.4 + 4) THEN reason := 'پرش غیرعادی';
  ELSIF p_boosts > ceil(eff_sec * 1.5 + 4) THEN reason := 'شتاب غیرعادی';
  ELSIF p_score > exp_score + 80 THEN reason := 'امتیاز دست‌کاری‌شده';
  END IF;

  IF reason <> '' THEN
    UPDATE public.nt_players SET cheat_flags = cheat_flags + 1, last_cheat_reason = reason, last_seen_at = NOW() WHERE id = rec.id;
    INSERT INTO public.nt_audit_logs (kind, actor, detail) VALUES ('cheat', '@' || rec.username, reason || ' (score=' || p_score || ', m=' || p_meters || ', s=' || p_seconds || ')');
    RETURN jsonb_build_object('accepted', FALSE, 'error', 'rejected', 'reason', reason);
  END IF;

  auth_score := LEAST(p_score, exp_score);
  xp_gain := CASE WHEN m = 'practice' THEN LEAST(25, round(p_meters / 40.0)::integer) ELSE round(p_meters / 12.0 + p_gems * 2 + comp_stage * 12 + p_near_misses * 3)::integer END;
  gems_add := CASE WHEN settled THEN 0 WHEN m = 'practice' THEN LEAST(10, floor(p_gems / 2.0)::integer) ELSE p_gems END;
  prev_wk := CASE WHEN rec.weekly_key = wk THEN rec.weekly_best ELSE 0 END;
  next_camp := CASE WHEN m = 'stage' AND p_stage_cleared THEN GREATEST(rec.campaign_stage, p_stage_num + 1) ELSE rec.campaign_stage END;
  next_stars := CASE WHEN m = 'stage' AND p_stage_cleared THEN LEAST(next_camp * 3, rec.total_stars + GREATEST(1, LEAST(3, p_stars_earned))) ELSE rec.total_stars END;

  -- ★ سکه: همان فرمول بازی (متر/الماس/جاخالی/مرحله × پاداش رکورد + هدیهٔ اولین بازی روز)
  IF m <> 'practice' AND coins_on AND NOT settled THEN
    base_coins := GREATEST(0, p_meters) * COALESCE((eco->>'coinsPerMeter')::numeric, 0.05)
                + GREATEST(0, p_gems) * COALESCE((eco->>'coinsPerGem')::numeric, 1)
                + GREATEST(0, p_near_misses) * COALESCE((eco->>'coinsPerNearMiss')::numeric, 2)
                + GREATEST(0, p_stage) * COALESCE((eco->>'coinsPerStage')::numeric, 40);
    daily_bonus := GREATEST(0, COALESCE((eco->>'dailyBonus')::numeric, 100))::integer;
    bonus_ok := rec.last_bonus_at IS NULL
             OR (NOW() AT TIME ZONE 'Asia/Tehran')::date <> (rec.last_bonus_at AT TIME ZONE 'Asia/Tehran')::date;
    coin_cap := ceil(base_coins * GREATEST(1, COALESCE((eco->>'recordBonus')::numeric, 1.2)))::integer + 1;
    IF p_coins IS NULL THEN
      coins_add := round(base_coins)::integer + CASE WHEN bonus_ok THEN daily_bonus ELSE 0 END;
      used_bonus := bonus_ok AND daily_bonus > 0;
    ELSE
      coins_add := LEAST(GREATEST(p_coins, 0), coin_cap + CASE WHEN bonus_ok THEN daily_bonus ELSE 0 END);
      used_bonus := coins_add > coin_cap;
    END IF;
  END IF;

  -- کلید رایگان (فقط اگر سازنده در اقتصاد زنده روشن کرده باشد)
  IF m <> 'practice' AND NOT settled AND COALESCE(p_keys, 0) > 0 THEN
    key_cap := CASE WHEN COALESCE((eco->>'runsPerKey')::numeric, 0) > 0 THEN 1 ELSE 0 END
             + CASE WHEN COALESCE((eco->>'metersPerKey')::numeric, 0) > 0
                    THEN floor(GREATEST(0, p_meters) / GREATEST(1, (eco->>'metersPerKey')::numeric))::integer + 1 ELSE 0 END;
    keys_add := GREATEST(0, LEAST(p_keys, key_cap, 5));
  END IF;

  IF sess.id IS NOT NULL THEN
    UPDATE public.nt_run_sessions SET finished_at = NOW(), accepted = TRUE, score = auth_score, meters = p_meters, gems = p_gems,
      near_misses = p_near_misses, jumps = p_jumps, lane_changes = p_lane_changes, boosts = p_boosts,
      stage_reached = comp_stage, seconds = p_seconds, coins = coins_add, client_run_id = crid, keys_earned = keys_add
    WHERE id = sess.id;
  ELSE
    INSERT INTO public.nt_run_sessions (id, player_id, mode, stage_num, finished_at, accepted, score, meters, gems, near_misses, jumps, lane_changes, boosts, stage_reached, seconds, coins, client_run_id, keys_earned)
    VALUES ('off_' || encode(gen_random_bytes(8), 'hex'), rec.id, m, p_stage_num, NOW(), TRUE, auth_score, p_meters, p_gems, p_near_misses, p_jumps, p_lane_changes, p_boosts, comp_stage, p_seconds, coins_add, crid, keys_add);
  END IF;

  UPDATE public.nt_players SET
    xp = xp + xp_gain,
    level = public._nt_level(xp + xp_gain),
    wallet = wallet + gems_add,
    coins = coins + coins_add,
    total_coins = total_coins + coins_add,
    box_keys = LEAST(999, box_keys + keys_add),
    last_bonus_at = CASE WHEN used_bonus THEN NOW() ELSE last_bonus_at END,
    best_score = CASE WHEN m = 'endless' THEN GREATEST(best_score, auth_score) ELSE best_score END,
    weekly_best = CASE WHEN m = 'endless' THEN GREATEST(prev_wk, auth_score) ELSE prev_wk END,
    weekly_key = wk,
    best_meters = CASE WHEN m = 'practice' THEN best_meters ELSE GREATEST(best_meters, p_meters) END,
    best_stage = CASE WHEN m = 'practice' THEN best_stage ELSE GREATEST(best_stage, comp_stage) END,
    campaign_stage = next_camp,
    total_stars = next_stars,
    total_games = total_games + CASE WHEN m = 'practice' THEN 0 ELSE 1 END,
    total_gems = total_gems + gems_add,
    total_meters = total_meters + p_meters,
    total_near = total_near + p_near_misses,
    total_jumps = total_jumps + p_jumps,
    total_lane_changes = total_lane_changes + GREATEST(0, p_lane_changes),
    play_seconds = play_seconds + p_seconds,
    start_shields = CASE WHEN p_shield_used AND start_shields > 0 THEN start_shields - 1 ELSE start_shields END,
    last_seen_at = NOW()
  WHERE id = rec.id RETURNING * INTO rec;

  IF coins_add > 0 THEN
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason, meta)
    VALUES (rec.id, 'coins', coins_add, 'run', jsonb_build_object('mode', m, 'meters', p_meters, 'clientRunId', crid, 'dailyBonus', used_bonus));
  END IF;

  RETURN jsonb_build_object('accepted', TRUE, 'score', auth_score, 'coinsEarned', coins_add, 'keysEarned', keys_add,
                            'player', public._nt_player_json(rec));
END;
$$;

-- ۹-۶) ★ فروشگاه: همه‌چیز با «سکه» (توپ، سپر، آهن‌ربا، قدرت، ارتقا) — کلید جعبه با «الماس»
--      p_item: skin | shield | magnet | power | powerUpgrade | boxKey      p_skin_id: شناسهٔ توپ یا قدرت
CREATE OR REPLACE FUNCTION public.nt_shop_buy(p_token TEXT, p_item TEXT, p_skin_id TEXT DEFAULT NULL)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  kc public.nt_key_config;
  live JSONB;
  eco JSONB;
  prices JSONB := public.nt_shop_prices_json();
  sub TEXT := COALESCE(p_skin_id, '');
  price BIGINT;
  dprice INTEGER;
  lvl INTEGER;
  gain BIGINT;
  mag_default BIGINT[] := ARRAY[8000, 18000, 34000];
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, '')) FOR UPDATE;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;

  IF p_item = 'skin' THEN
    IF sub = '' THEN RETURN jsonb_build_object('error', 'توپ پیدا نشد'); END IF;
    IF rec.owned_balls ? sub THEN
      UPDATE public.nt_players SET selected_ball = sub, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
      RETURN jsonb_build_object('player', public._nt_player_json(rec));
    END IF;
    IF NOT public._nt_ball_buyable(sub) THEN
      RETURN jsonb_build_object('error', 'این توپ فعلاً در فروشگاه غیرفعال است');
    END IF;
    price := public._nt_coin_price(sub);
    IF price IS NULL THEN RETURN jsonb_build_object('error', 'توپ پیدا نشد'); END IF;
    IF rec.coins < price THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;
    UPDATE public.nt_players SET coins = coins - price, owned_balls = owned_balls || to_jsonb(sub),
      selected_ball = sub, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'coins', -price, 'ball:' || sub);
    RETURN jsonb_build_object('player', public._nt_player_json(rec), 'spent', price, 'currency', 'coins');

  ELSIF p_item = 'shield' THEN
    price := GREATEST(0, COALESCE((prices->>'shield')::bigint, 4200));
    IF rec.coins < price THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;
    UPDATE public.nt_players SET coins = coins - price, start_shields = start_shields + 1, last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'coins', -price, 'shield');
    RETURN jsonb_build_object('player', public._nt_player_json(rec), 'spent', price, 'currency', 'coins');

  ELSIF p_item = 'magnet' THEN
    lvl := COALESCE(rec.magnet_level, 0);
    IF lvl >= 3 THEN RETURN jsonb_build_object('error', 'حداکثر سطح'); END IF;
    price := GREATEST(0, COALESCE((prices->>('magnet' || (lvl + 1)))::bigint, mag_default[lvl + 1]));
    IF rec.coins < price THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;
    UPDATE public.nt_players SET coins = coins - price, magnet_level = lvl + 1, last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'coins', -price, 'magnet:' || (lvl + 1));
    RETURN jsonb_build_object('player', public._nt_player_json(rec), 'spent', price, 'currency', 'coins');

  ELSIF p_item = 'power' THEN
    IF sub NOT IN ('slowmo', 'doubleGem', 'nitro', 'shockwave', 'ghost') THEN
      RETURN jsonb_build_object('error', 'قدرت پیدا نشد');
    END IF;
    price := GREATEST(0, COALESCE((prices->>('power:' || sub))::bigint, 6000));
    IF rec.coins < price THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;
    UPDATE public.nt_players SET coins = coins - price,
      power_stock = jsonb_set(COALESCE(power_stock, '{}'::jsonb), ARRAY[sub], to_jsonb(COALESCE((power_stock->>sub)::integer, 0) + 1)),
      last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'coins', -price, 'power:' || sub);
    RETURN jsonb_build_object('player', public._nt_player_json(rec), 'spent', price, 'currency', 'coins');

  ELSIF p_item = 'powerUpgrade' THEN
    IF sub NOT IN ('slowmo', 'doubleGem', 'nitro', 'ghost') THEN
      RETURN jsonb_build_object('error', 'قدرت پیدا نشد');
    END IF;
    lvl := COALESCE((rec.power_levels->>sub)::integer, 0);
    IF lvl >= 3 THEN RETURN jsonb_build_object('error', 'حداکثر ارتقا'); END IF;
    price := GREATEST(0, COALESCE((prices->>('upgrade:' || sub || ':' || (lvl + 1)))::bigint, 6000 * (lvl + 1)));
    IF rec.coins < price THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;
    UPDATE public.nt_players SET coins = coins - price,
      power_levels = jsonb_set(COALESCE(power_levels, '{}'::jsonb), ARRAY[sub], to_jsonb(lvl + 1)),
      last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'coins', -price, 'upgrade:' || sub || ':' || (lvl + 1));
    RETURN jsonb_build_object('player', public._nt_player_json(rec), 'spent', price, 'currency', 'coins');

  ELSIF p_item = 'boxKey' THEN
    -- همان قیمتی که بازی نشان می‌دهد: الماس (nt_key_config)
    SELECT * INTO kc FROM public.nt_key_config WHERE id = 1;
    IF NOT COALESCE(kc.purchasable, TRUE) THEN RETURN jsonb_build_object('error', 'خرید کلید بسته است'); END IF;
    dprice := GREATEST(0, COALESCE(kc.diamond_price, 25));
    IF rec.wallet < dprice THEN RETURN jsonb_build_object('error', 'الماس کافی نداری'); END IF;
    UPDATE public.nt_players SET wallet = wallet - dprice, box_keys = LEAST(999, box_keys + 1), last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'diamonds', -dprice, 'boxKey');
    RETURN jsonb_build_object('player', public._nt_player_json(rec), 'spent', dprice, 'currency', 'diamonds');

  ELSIF p_item IN ('coinBundle', 'diamondBundle', 'iap') THEN
    live := public._nt_live();
    eco := COALESCE(live->'economy', '{}'::jsonb);
    IF COALESCE((live->>'iapEnabled')::boolean, FALSE) = FALSE THEN
      RETURN jsonb_build_object('error', 'خرید با پول واقعی فعلاً خاموش است');
    END IF;
    IF p_item = 'coinBundle' AND COALESCE((live->>'buyCoinsEnabled')::boolean, FALSE) = FALSE THEN
      RETURN jsonb_build_object('error', 'فروش سکه خاموش است');
    END IF;
    dprice := GREATEST(1, COALESCE((eco->>'coinsPerDiamond')::integer, 120));
    gain := GREATEST(1, COALESCE((eco->>'diamondsPerCoinBundle')::bigint, 25)) * 40;
    IF rec.wallet < dprice THEN RETURN jsonb_build_object('error', 'الماس کافی نداری'); END IF;
    UPDATE public.nt_players SET wallet = wallet - dprice, coins = coins + gain, total_coins = total_coins + gain,
      last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'coins', gain, 'bundle');
    RETURN jsonb_build_object('player', public._nt_player_json(rec));
  END IF;

  RETURN jsonb_build_object('error', 'آیتم نامعتبر');
END;
$$;

-- ۹-۷) ★ جعبهٔ شانس: هزینه «دقیقاً یک‌بار» و با روش انتخابی سازنده (nt_box_pay: key | diamonds | coins)
CREATE OR REPLACE FUNCTION public.nt_box_open(p_token TEXT, p_tier TEXT DEFAULT 'bronze')
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  live JSONB := public._nt_live();
  pay public.nt_box_pay;
  def JSONB;
  drops JSONB;
  d JSONB;
  chosen JSONB;
  reward JSONB;
  total NUMERIC := 0;
  pick NUMERIC;
  kind TEXT;
  amount BIGINT := 0;
  ball_id TEXT := '';
  mode TEXT;
  cost_coins BIGINT := 0;
  cost_diamonds INTEGER := 0;
  cost_keys INTEGER := 0;
  lo NUMERIC;
  hi NUMERIC;
  pool TEXT[];
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, '')) FOR UPDATE;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;
  IF COALESCE((live->>'boxesEnabled')::boolean, TRUE) = FALSE THEN
    RETURN jsonb_build_object('error', 'جعبه‌های شانس خاموش است');
  END IF;

  SELECT elem INTO def FROM jsonb_array_elements(COALESCE(live->'boxes', '[]'::jsonb)) elem
  WHERE elem->>'tier' = p_tier LIMIT 1;
  IF def IS NULL THEN RETURN jsonb_build_object('error', 'جعبه پیدا نشد یا خاموش است'); END IF;

  SELECT * INTO pay FROM public.nt_box_pay WHERE id = 1;
  mode := COALESCE(pay.mode, 'key');
  IF mode = 'key' THEN
    cost_keys := GREATEST(1, COALESCE((def->>'keyCost')::integer, 1));
    IF rec.box_keys < cost_keys THEN RETURN jsonb_build_object('error', 'کلید کافی نداری'); END IF;
  ELSIF mode = 'diamonds' THEN
    cost_diamonds := GREATEST(1, COALESCE(pay.diamond_cost, 40));
    IF rec.wallet < cost_diamonds THEN RETURN jsonb_build_object('error', 'الماس کافی نداری'); END IF;
  ELSE
    mode := 'coins';
    cost_coins := GREATEST(0, COALESCE((def->>'coinCost')::bigint, 0));
    IF rec.coins < cost_coins THEN RETURN jsonb_build_object('error', 'سکه کافی نداری'); END IF;
  END IF;

  -- قرعه با وزن شانس‌ها
  drops := COALESCE(def->'drops', '[]'::jsonb);
  SELECT COALESCE(sum(GREATEST(0, COALESCE((elem->>'weight')::numeric, 0))), 0) INTO total FROM jsonb_array_elements(drops) elem;
  IF total > 0 THEN
    pick := random() * total;
    FOR d IN SELECT value FROM jsonb_array_elements(drops) LOOP
      pick := pick - GREATEST(0, COALESCE((d->>'weight')::numeric, 0));
      IF pick <= 0 THEN chosen := d; EXIT; END IF;
    END LOOP;
  END IF;
  IF chosen IS NULL THEN chosen := drops->0; END IF;
  reward := COALESCE(chosen->'reward', '{"kind":"coins","min":100,"max":500}'::jsonb);
  kind := COALESCE(reward->>'kind', 'coins');
  lo := (reward->>'min')::numeric;
  hi := (reward->>'max')::numeric;

  -- ۱) هزینه یک‌بار کم می‌شود
  UPDATE public.nt_players SET coins = coins - cost_coins, wallet = wallet - cost_diamonds, box_keys = box_keys - cost_keys,
    boxes_opened = boxes_opened + 1, last_seen_at = NOW()
  WHERE id = rec.id RETURNING * INTO rec;

  -- ۲) جایزه یک‌بار واریز می‌شود
  IF kind IN ('ball', 'skin') THEN
    SELECT array_agg(x.id) INTO pool
    FROM (SELECT (elem->>'id') AS id FROM jsonb_array_elements(COALESCE(live->'balls', '[]'::jsonb)) elem
          UNION SELECT key FROM jsonb_each_text(public._nt_coin_catalog())) x
    WHERE x.id IS NOT NULL AND NOT (rec.owned_balls ? x.id);
    IF pool IS NULL OR array_length(pool, 1) IS NULL THEN
      kind := 'coins'; lo := 500; hi := 500;          -- همهٔ توپ‌ها را دارد ⇒ ۵۰۰ سکه
    ELSE
      kind := 'ball';
      ball_id := pool[1 + floor(random() * array_length(pool, 1))::integer];
      amount := 1;
      UPDATE public.nt_players SET owned_balls = owned_balls || to_jsonb(ball_id) WHERE id = rec.id RETURNING * INTO rec;
    END IF;
  ELSIF kind = 'magnet' AND COALESCE(rec.magnet_level, 0) >= 3 THEN
    kind := 'coins'; lo := 500; hi := 500;            -- آهن‌ربا کامل است ⇒ ۵۰۰ سکه
  END IF;

  IF kind = 'coins' THEN
    lo := COALESCE(lo, 100); hi := GREATEST(lo, COALESCE(hi, 500));
    amount := round(lo + random() * (hi - lo))::bigint;
    UPDATE public.nt_players SET coins = coins + amount, total_coins = total_coins + amount WHERE id = rec.id RETURNING * INTO rec;
  ELSIF kind IN ('diamonds', 'gems') THEN
    kind := 'diamonds';
    lo := COALESCE(lo, 20); hi := GREATEST(lo, COALESCE(hi, 80));
    amount := round(lo + random() * (hi - lo))::bigint;
    UPDATE public.nt_players SET wallet = wallet + amount WHERE id = rec.id RETURNING * INTO rec;
  ELSIF kind = 'xp' THEN
    lo := COALESCE(lo, 50); hi := GREATEST(lo, COALESCE(hi, 200));
    amount := round(lo + random() * (hi - lo))::bigint;
    UPDATE public.nt_players SET xp = xp + amount, level = public._nt_level((xp + amount)::integer) WHERE id = rec.id RETURNING * INTO rec;
  ELSIF kind = 'shield' THEN
    amount := GREATEST(1, COALESCE((reward->>'count')::integer, 1));
    UPDATE public.nt_players SET start_shields = start_shields + amount WHERE id = rec.id RETURNING * INTO rec;
  ELSIF kind = 'magnet' THEN
    amount := 1;
    UPDATE public.nt_players SET magnet_level = LEAST(3, magnet_level + 1) WHERE id = rec.id RETURNING * INTO rec;
  ELSIF kind = 'key' THEN
    amount := GREATEST(1, COALESCE((reward->>'count')::integer, 1));
    UPDATE public.nt_players SET box_keys = LEAST(999, box_keys + amount) WHERE id = rec.id RETURNING * INTO rec;
  ELSIF kind <> 'ball' THEN
    -- جایزهٔ ناشناخته در تنظیمات زنده: هزینه گرفته شده، پس حتماً چیزی داده می‌شود
    kind := 'coins'; amount := 100;
    UPDATE public.nt_players SET coins = coins + amount, total_coins = total_coins + amount WHERE id = rec.id RETURNING * INTO rec;
  END IF;

  INSERT INTO public.nt_lucky_boxes (player_id, price_gems, prize_kind, prize_value, prize_skin, tier, paid_with, cost_coins, keys_spent, seed)
  VALUES (rec.id, cost_diamonds, kind, amount, NULLIF(ball_id, ''), p_tier, mode, cost_coins, cost_keys, random());

  IF cost_coins > 0 THEN
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'coins', -cost_coins, 'box:' || p_tier);
  END IF;
  IF cost_diamonds > 0 THEN
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'diamonds', -cost_diamonds, 'box:' || p_tier);
  END IF;
  IF kind = 'coins' AND amount > 0 THEN
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'coins', amount, 'boxPrize:' || p_tier);
  ELSIF kind = 'diamonds' AND amount > 0 THEN
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason) VALUES (rec.id, 'diamonds', amount, 'boxPrize:' || p_tier);
  END IF;

  RETURN jsonb_build_object(
    'outcome', jsonb_build_object('kind', kind, 'amount', amount, 'ballId', ball_id, 'tier', p_tier, 'paidWith', mode,
                                  'costCoins', cost_coins, 'costDiamonds', cost_diamonds, 'costKeys', cost_keys),
    'player', public._nt_player_json(rec));
END;
$$;

-- همان تابعی که بازی صدا می‌زند
CREATE OR REPLACE FUNCTION public.nt_box_open_paid(p_token TEXT, p_tier TEXT DEFAULT 'bronze')
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
BEGIN
  RETURN public.nt_box_open(p_token, p_tier);
END;
$$;

-- ۹-۸) ★ انتقال یک‌بارهٔ کیف پول گوشی به سرور
--      بار اول: بیشترینِ (سرور، گوشی) ذخیره می‌شود تا هیچ‌کس سکه‌ای از دست ندهد.
--      بعد از آن: سرور مرجع است و این تابع دیگر موجودی را دست نمی‌زند (ضدتقلب).
CREATE OR REPLACE FUNCTION public.nt_sync_wallet(
  p_token TEXT, p_coins BIGINT DEFAULT NULL, p_wallet INTEGER DEFAULT NULL,
  p_box_keys INTEGER DEFAULT NULL, p_boxes_opened INTEGER DEFAULT NULL, p_owned_balls JSONB DEFAULT NULL,
  p_exact BOOLEAN DEFAULT TRUE
) RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  first_time BOOLEAN;
  owned JSONB;
  dev_coins BIGINT := LEAST(5000000, GREATEST(0, COALESCE(p_coins, 0)));
  dev_wallet INTEGER := LEAST(500000, GREATEST(0, COALESCE(p_wallet, 0)));
  dev_keys INTEGER := LEAST(999, GREATEST(0, COALESCE(p_box_keys, 0)));
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, '')) FOR UPDATE;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  first_time := NOT COALESCE(rec.wallet_migrated, FALSE);

  IF first_time THEN
    owned := rec.owned_balls;
    IF p_owned_balls IS NOT NULL AND jsonb_typeof(p_owned_balls) = 'array' THEN
      SELECT COALESCE(jsonb_agg(DISTINCT x), '["shahab"]'::jsonb) INTO owned
      FROM jsonb_array_elements_text(rec.owned_balls || p_owned_balls) x;
    END IF;
    UPDATE public.nt_players SET
      coins = GREATEST(coins, dev_coins),
      total_coins = GREATEST(total_coins, coins, dev_coins),
      wallet = GREATEST(wallet, dev_wallet),
      box_keys = GREATEST(box_keys, dev_keys),
      boxes_opened = GREATEST(boxes_opened, COALESCE(p_boxes_opened, 0)),
      owned_balls = owned,
      wallet_migrated = TRUE,
      last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason, meta)
    VALUES (rec.id, 'coins', rec.coins, 'migrate:1.8.9',
            jsonb_build_object('deviceCoins', p_coins, 'deviceDiamonds', p_wallet, 'deviceKeys', p_box_keys));
  ELSE
    UPDATE public.nt_players SET
      boxes_opened = GREATEST(boxes_opened, COALESCE(p_boxes_opened, boxes_opened)),
      last_seen_at = NOW()
    WHERE id = rec.id RETURNING * INTO rec;
  END IF;

  RETURN jsonb_build_object('player', public._nt_player_json(rec), 'migratedNow', first_time);
END;
$$;

-- ۹-۹) ★ رمز حساب: هش و بررسی با «همان» نمک (قبلاً دو نمک متفاوت ⇒ ورود همیشه ناموفق)
CREATE OR REPLACE FUNCTION public._nt_hash_password(p_password TEXT)
RETURNS TEXT LANGUAGE plpgsql VOLATILE SET search_path = public, extensions AS $$
DECLARE salt TEXT := encode(gen_random_bytes(16), 'hex');
BEGIN
  RETURN 'pg$' || salt || '$' || encode(digest(convert_to(salt || COALESCE(p_password, ''), 'UTF8'), 'sha256'), 'hex');
END;
$$;

CREATE OR REPLACE FUNCTION public._nt_password_ok(p_hash TEXT, p_password TEXT)
RETURNS BOOLEAN LANGUAGE plpgsql STABLE SET search_path = public, extensions AS $$
BEGIN
  IF COALESCE(p_hash, '') NOT LIKE 'pg$%' THEN RETURN FALSE; END IF;
  RETURN split_part(p_hash, '$', 3) =
         encode(digest(convert_to(split_part(p_hash, '$', 2) || COALESCE(p_password, ''), 'UTF8'), 'sha256'), 'hex');
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_set_password(p_token TEXT, p_password TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players;
BEGIN
  IF length(COALESCE(p_password, '')) < 6 THEN
    RETURN jsonb_build_object('error', 'رمز باید حداقل ۶ کاراکتر باشد');
  END IF;
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  UPDATE public.nt_players SET password_hash = public._nt_hash_password(p_password),
    login_fails = 0, login_locked_until = NULL, last_seen_at = NOW()
  WHERE id = rec.id;
  RETURN jsonb_build_object('ok', TRUE);
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_register_password(p_token TEXT, p_password TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
BEGIN
  RETURN public.nt_set_password(p_token, p_password);
END;
$$;

-- ورود با شناسه + رمز ⇒ توکن جدید. بعد از ۸ تلاش غلط، ۱۰ دقیقه قفل می‌شود.
CREATE OR REPLACE FUNCTION public.nt_login(p_username TEXT, p_password TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players; new_token TEXT;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE username = lower(trim(COALESCE(p_username, ''))) FOR UPDATE;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'شناسه یا رمز اشتباه است'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'حساب مسدود است'); END IF;
  IF rec.login_locked_until IS NOT NULL AND rec.login_locked_until > NOW() THEN
    RETURN jsonb_build_object('error', 'به‌خاطر چند تلاش ناموفق، ورود تا چند دقیقه قفل است');
  END IF;
  IF COALESCE(rec.password_hash, '') = '' THEN
    RETURN jsonb_build_object('error', 'برای این حساب هنوز رمزی ثبت نشده؛ از تنظیمات بازی رمز بگذار');
  END IF;
  IF NOT public._nt_password_ok(rec.password_hash, p_password) THEN
    UPDATE public.nt_players SET login_fails = login_fails + 1,
      login_locked_until = CASE WHEN login_fails + 1 >= 8 THEN NOW() + INTERVAL '10 minutes' ELSE login_locked_until END
    WHERE id = rec.id;
    RETURN jsonb_build_object('error', 'شناسه یا رمز اشتباه است');
  END IF;
  -- ★ پیشوند ntzp_ الزامی است: nt_me توکن بدون این پیشوند را «unauthorized» می‌داند
  --   (در ۱.۸.۸ توکنِ ورود پیشوند نداشت ⇒ ورود با رمز بلافاصله از حساب بیرون می‌انداخت)
  new_token := 'ntzp_' || encode(gen_random_bytes(24), 'hex');
  UPDATE public.nt_players SET token_hash = public._nt_sha256(new_token), login_fails = 0, login_locked_until = NULL,
    last_seen_at = NOW()
  WHERE id = rec.id RETURNING * INTO rec;
  RETURN jsonb_build_object('token', new_token, 'player', public._nt_player_json(rec));
END;
$$;

-- ۹-۱۰) ابزار سازنده (فقط service_role): تنظیم دقیق کیف پول + بازنشانی رمز
CREATE OR REPLACE FUNCTION public.nt_admin_set_wallet(
  p_username TEXT, p_coins BIGINT DEFAULT NULL, p_wallet INTEGER DEFAULT NULL, p_box_keys INTEGER DEFAULT NULL
) RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE old public.nt_players; rec public.nt_players;
BEGIN
  SELECT * INTO old FROM public.nt_players WHERE username = lower(trim(COALESCE(p_username, ''))) FOR UPDATE;
  IF old.id IS NULL THEN RETURN jsonb_build_object('error', 'کاربر پیدا نشد'); END IF;
  UPDATE public.nt_players SET
    coins = GREATEST(0, COALESCE(p_coins, coins)),
    total_coins = GREATEST(total_coins, COALESCE(p_coins, 0)),
    wallet = GREATEST(0, COALESCE(p_wallet, wallet)),
    box_keys = LEAST(999, GREATEST(0, COALESCE(p_box_keys, box_keys))),
    wallet_migrated = TRUE,                    -- مقدار سازنده مرجع است
    last_seen_at = NOW()
  WHERE id = old.id RETURNING * INTO rec;
  IF rec.coins <> old.coins THEN
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason, meta)
    VALUES (rec.id, 'coins', rec.coins - old.coins, 'admin:set', jsonb_build_object('by', 'creator', 'from', old.coins, 'to', rec.coins));
  END IF;
  IF rec.wallet <> old.wallet THEN
    INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason, meta)
    VALUES (rec.id, 'diamonds', rec.wallet - old.wallet, 'admin:set', jsonb_build_object('by', 'creator', 'from', old.wallet, 'to', rec.wallet));
  END IF;
  RETURN jsonb_build_object('player', public._nt_player_json(rec));
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_admin_reset_password(p_username TEXT, p_new_password TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players;
BEGIN
  IF length(COALESCE(p_new_password, '')) < 6 THEN
    RETURN jsonb_build_object('error', 'رمز جدید باید حداقل ۶ کاراکتر باشد');
  END IF;
  UPDATE public.nt_players SET password_hash = public._nt_hash_password(p_new_password),
    login_fails = 0, login_locked_until = NULL
  WHERE username = lower(trim(COALESCE(p_username, ''))) RETURNING * INTO rec;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'کاربر پیدا نشد'); END IF;
  RETURN jsonb_build_object('ok', TRUE, 'username', rec.username);
END;
$$;

-- ۹-۱۱) نرخ‌های سکه فقط وقتی «هنوز ثبت نشده‌اند» مقداردهی می‌شوند
--       (قبلاً هر بار اجرای فایل، نرخ‌های دلخواه سازنده را به پیش‌فرض برمی‌گرداند)
DO $$ BEGIN
  IF (SELECT payload->'economy'->'coinsPerMeter' FROM public.nt_live_config WHERE id = 1) IS NULL THEN
    PERFORM public.nt_set_coin_rates();
  END IF;
END $$;

-- ۹-۱۲) ★ دسترسی‌ها — از صفر و یک‌دست:
--       همهٔ توابع نورتاز از PUBLIC/anon گرفته می‌شود؛ service_role همه را دارد؛
--       فقط توابعی که خودِ بازی صدا می‌زند برای anon/authenticated باز می‌شود.
DO $$
DECLARE
  r RECORD;
  player_rpcs TEXT[] := ARRAY[
    'nt_bootstrap', 'nt_check_username', 'nt_register', 'nt_me', 'nt_patch_me',
    'nt_run_start', 'nt_run_finish', 'nt_shop_buy', 'nt_claim_reward', 'nt_leaderboard',
    'nt_messages', 'nt_claim_message', 'nt_send_feedback',
    'nt_login', 'nt_set_password', 'nt_register_password',
    'nt_sync_wallet', 'nt_box_open', 'nt_box_open_paid', 'nt_box_keys_fix',
    'nt_buy_key', 'nt_buy_shield_coins', 'nt_buy_magnet_coins', 'nt_buy_power_coins',
    'nt_store_order', 'nt_report_error'
  ];
BEGIN
  FOR r IN
    SELECT p.oid::regprocedure::text AS sig, p.proname AS name
    FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.prokind = 'f' AND (p.proname LIKE 'nt\_%' OR p.proname LIKE '\_nt\_%')
  LOOP
    EXECUTE 'REVOKE ALL ON FUNCTION ' || r.sig || ' FROM PUBLIC, anon, authenticated';
    EXECUTE 'GRANT EXECUTE ON FUNCTION ' || r.sig || ' TO service_role';
    IF r.name = ANY(player_rpcs) THEN
      EXECUTE 'GRANT EXECUTE ON FUNCTION ' || r.sig || ' TO anon, authenticated';
    END IF;
  END LOOP;
END $$;

-- جدول‌ها: فقط service_role (پنل سازنده)؛ بازیکن هیچ دسترسی مستقیمی ندارد
DO $$
DECLARE t RECORD;
BEGIN
  FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename LIKE 'nt\_%' LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t.tablename);
    EXECUTE format('REVOKE ALL ON TABLE public.%I FROM PUBLIC, anon, authenticated', t.tablename);
    EXECUTE format('GRANT ALL ON TABLE public.%I TO service_role', t.tablename);
  END LOOP;
END $$;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO service_role;

-- ============================================================================
--  ۱۰) نورتاز ۱.۹.۰ — تنظیمات زندهٔ آنی، خرید سکه/الماس با سوئیچ سازنده،
--      پیام صوتی برای کاربر، ادامهٔ بازی با سکه، رمز و نام کاربری سخت‌گیرانه
--      و قیمت‌های متعادل‌شده
--  Supabase → SQL Editor → کل فایل ۱.۹.۰ را Run کن (خودکفا، اجرای دوباره بی‌خطر).
-- ============================================================================

-- ۱۰-۰) ستون‌های جدید
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS revive_run   TEXT    NOT NULL DEFAULT '';
ALTER TABLE public.nt_players ADD COLUMN IF NOT EXISTS revive_count INTEGER NOT NULL DEFAULT 0;

-- ─────────────────────────────────────────────────────────────────────────────
-- ۱۰-۱) ★ پخشِ آنی تنظیمات: ناشرِ تنظیمات یک «مُهر زمانی» را جلو می‌برد و
--         بازیکن همان مُهر را هر چند ثانیه می‌پرسد؛ اگر عوض شده بود، تنظیمات
--         و موجودی را دوباره می‌گیرد. (ارزان‌ترین راه بدون Websocket)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.nt_live_stamp (
  id INTEGER PRIMARY KEY DEFAULT 1,
  at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
INSERT INTO public.nt_live_stamp (id) VALUES (1) ON CONFLICT (id) DO NOTHING;
ALTER TABLE public.nt_live_stamp ENABLE ROW LEVEL SECURITY;

-- SECURITY DEFINER: تا هر نقشی (سازنده با service_role / بازیکن با anon) بتواند مُهر را جلو ببرد
CREATE OR REPLACE FUNCTION public._nt_bump_stamp()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  UPDATE public.nt_live_stamp SET at = statement_timestamp() WHERE id = 1;
  RETURN NULL;
END;
$$;

DO $$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'nt_live_config', 'nt_store_config', 'nt_bundles', 'nt_ball_prices', 'nt_shop_prices',
    'nt_boxes', 'nt_box_pay', 'nt_key_config', 'nt_payment_config', 'nt_config', 'nt_messages'
  ] LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS nt_stamp ON public.%I', t);
    EXECUTE format('CREATE TRIGGER nt_stamp AFTER INSERT OR UPDATE ON public.%I FOR EACH STATEMENT EXECUTE FUNCTION public._nt_bump_stamp()', t);
  END LOOP;
END $$;

-- ویرایش دستی کیف پول توسط سازنده هم آنی به گوشی می‌رسد (فقط وقتی کلید service_role باشد)
CREATE OR REPLACE FUNCTION public._nt_bump_wallet()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF current_user = 'service_role' AND (
       NEW.coins IS DISTINCT FROM OLD.coins OR NEW.wallet IS DISTINCT FROM OLD.wallet OR NEW.box_keys IS DISTINCT FROM OLD.box_keys
     ) THEN
    UPDATE public.nt_live_stamp SET at = statement_timestamp() WHERE id = 1;
  END IF;
  RETURN NULL;
END;
$$;
DROP TRIGGER IF EXISTS nt_stamp_wallet ON public.nt_players;
CREATE TRIGGER nt_stamp_wallet AFTER UPDATE ON public.nt_players
  FOR EACH ROW EXECUTE FUNCTION public._nt_bump_wallet();

CREATE OR REPLACE FUNCTION public.nt_live_version()
RETURNS TEXT LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT COALESCE(to_char(at, 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), '0') FROM public.nt_live_stamp WHERE id = 1;
$$;

-- ─────────────────────────────────────────────────────────────────────────────
-- ۱۰-۲) ★ پنل سازنده از مسیر Supabase هم باید بنویسد (قبلاً فقط publishLiveConfig
--         کار می‌کرد و در Supabase هیچ‌وقت ذخیره نمی‌شد ⇒ تنظیمات اعمال نمی‌شد)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.nt_set_live(p_payload JSONB)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  INSERT INTO public.nt_live_config (id, payload, updated_at)
  VALUES (1, COALESCE(p_payload, '{}'::jsonb), NOW())
  ON CONFLICT (id) DO UPDATE SET payload = COALESCE(public.nt_live_config.payload, '{}'::jsonb) || EXCLUDED.payload, updated_at = NOW();
  RETURN jsonb_build_object('ok', TRUE, 'live', public._nt_live());
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_get_live()
RETURNS JSONB LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT public._nt_live();
$$;

-- سوئیچ‌های فروشگاه با تومان (سکه / الماس) — خاموش = بخش کامل از فروشگاه می‌رود
CREATE OR REPLACE FUNCTION public.nt_set_store_section(p_kind TEXT, p_enabled BOOLEAN)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF p_kind = 'coins' THEN UPDATE public.nt_store_config SET coins_enabled = COALESCE(p_enabled, FALSE) WHERE id = 1;
  ELSE UPDATE public.nt_store_config SET diamonds_enabled = COALESCE(p_enabled, FALSE) WHERE id = 1; END IF;
  RETURN jsonb_build_object('ok', TRUE, 'store', public.nt_store_json());
END;
$$;

-- ─────────────────────────────────────────────────────────────────────────────
-- ۱۰-۳) پیام صوتی سازنده برای یک کاربر (ضبط‌شده در نسخهٔ سازنده، پخش‌شدن در بازی)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.nt_voice_notes (
  id          TEXT PRIMARY KEY,
  player_id   BIGINT NOT NULL REFERENCES public.nt_players(id) ON DELETE CASCADE,
  message_id  TEXT NOT NULL DEFAULT '',
  mime        TEXT   NOT NULL DEFAULT 'audio/webm',
  duration_ms INTEGER NOT NULL DEFAULT 0,
  size_bytes  INTEGER NOT NULL DEFAULT 0,
  data        BYTEA  NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS nt_voice_player_idx ON public.nt_voice_notes (player_id, created_at DESC);
CREATE INDEX IF NOT EXISTS nt_voice_message_idx ON public.nt_voice_notes (message_id) WHERE message_id <> '';
ALTER TABLE public.nt_voice_notes ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.nt_send_voice(
  p_target_username TEXT,
  p_data_base64 TEXT,
  p_mime TEXT DEFAULT 'audio/webm',
  p_duration_ms INTEGER DEFAULT 0,
  p_text TEXT DEFAULT '',
  p_gems INTEGER DEFAULT 0
) RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  vid TEXT;
  mid TEXT;
  raw BYTEA;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE username = lower(trim(COALESCE(p_target_username, '')));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'کاربر پیدا نشد'); END IF;
  IF length(COALESCE(p_data_base64, '')) < 200 THEN RETURN jsonb_build_object('error', 'صوتی ثبت نشده است'); END IF;
  IF length(p_data_base64) > 3200000 THEN RETURN jsonb_build_object('error', 'صدای ضبط‌شده بیش از حد بلند است (حداکثر ~۲ مگابایت)'); END IF;
  IF p_mime NOT IN ('audio/webm', 'audio/webm;codecs=opus', 'audio/ogg;codecs=opus', 'audio/mp4', 'audio/mpeg') THEN
    RETURN jsonb_build_object('error', 'فرمت صدا پشتیبانی نمی‌شود');
  END IF;
  raw := decode(replace(replace(p_data_base64, 'data:', ''), '\n', ''), 'base64');
  IF octet_length(raw) < 64 THEN RETURN jsonb_build_object('error', 'فایل صدا خراب است'); END IF;

  vid := 'vc_' || encode(gen_random_bytes(9), 'hex');
  mid := 'msg_' || encode(gen_random_bytes(9), 'hex');
  INSERT INTO public.nt_messages (id, kind, to_username, title, body, sender, gift_gems)
  VALUES (mid, 'direct', rec.username,
          '🎙️ پیام صوتی سازنده',
          left(COALESCE(p_text, ''), 600),
          'REZASHELBI', GREATEST(0, COALESCE(p_gems, 0)));
  INSERT INTO public.nt_voice_notes (id, player_id, message_id, mime, duration_ms, size_bytes, data)
  VALUES (vid, rec.id, mid, p_mime,
          LEAST(120000, GREATEST(0, COALESCE(p_duration_ms, 0))), octet_length(raw), raw);
  RETURN jsonb_build_object('ok', TRUE, 'voiceId', vid, 'messageId', mid, 'sizeBytes', octet_length(raw));
END;
$$;

-- فهرست صوتی‌های همین بازیکن (برای نشانهٔ 🎙️ در صندوق پیام)
CREATE OR REPLACE FUNCTION public.nt_voice_list(p_token TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE rec public.nt_players;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  RETURN jsonb_build_object('items', COALESCE((
    SELECT jsonb_agg(jsonb_build_object('id', v.id, 'messageId', v.message_id, 'mime', v.mime,
                                        'durationMs', v.duration_ms, 'sizeBytes', v.size_bytes,
                                        'createdAt', to_char(v.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'))
                      ORDER BY v.created_at DESC)
    FROM public.nt_voice_notes v WHERE v.player_id = rec.id
  ), '[]'::jsonb));
END;
$$;

-- دریافت خودِ صدا (فقط برای همان کاربر؛ بازیکن نمی‌تواند صوتی دیگری را بگیرد)
CREATE OR REPLACE FUNCTION public.nt_voice_get(p_token TEXT, p_voice_id TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE rec public.nt_players; v public.nt_voice_notes;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  SELECT * INTO v FROM public.nt_voice_notes WHERE id = p_voice_id AND player_id = rec.id;
  IF v.id IS NULL THEN RETURN jsonb_build_object('error', 'پیدا نشد'); END IF;
  RETURN jsonb_build_object('id', v.id, 'mime', v.mime, 'durationMs', v.duration_ms,
                            'data', encode(v.data, 'base64'));
END;
$$;

-- ─────────────────────────────────────────────────────────────────────────────
-- ۱۰-۴) ★ ادامهٔ همان بازی با سکه (قیمت و فعال/غیرفعال از پنل سازنده)
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO public.nt_shop_prices (item_key, coin_price, enabled) VALUES ('revive', 250, TRUE)
ON CONFLICT (item_key) DO NOTHING;

DROP FUNCTION IF EXISTS public.nt_set_shop_price(TEXT, BIGINT);
CREATE OR REPLACE FUNCTION public.nt_set_shop_price(p_item TEXT, p_coin_price BIGINT, p_enabled BOOLEAN DEFAULT NULL)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  INSERT INTO public.nt_shop_prices (item_key, coin_price, enabled, updated_at)
  VALUES (p_item, GREATEST(0, COALESCE(p_coin_price, 0)), COALESCE(p_enabled, TRUE), NOW())
  ON CONFLICT (item_key) DO UPDATE SET
    coin_price = GREATEST(0, COALESCE(p_coin_price, public.nt_shop_prices.coin_price)),
    enabled = COALESCE(p_enabled, public.nt_shop_prices.enabled),
    updated_at = NOW();
  RETURN jsonb_build_object('ok', TRUE, 'item', p_item, 'coinPrice', GREATEST(0, COALESCE(p_coin_price, 0)));
END;
$$;


-- ★ جدول قیمت‌ها: «فعال/غیرفعال» نباید قیمت را گم کند (بازی و سرور باید یک عدد ببینند)
CREATE OR REPLACE FUNCTION public.nt_shop_prices_json()
RETURNS JSONB LANGUAGE sql STABLE AS $$
  SELECT COALESCE(jsonb_object_agg(item_key, coin_price), '{}'::jsonb) FROM public.nt_shop_prices;
$$;

CREATE OR REPLACE FUNCTION public._nt_shop_price(p_key TEXT, p_fallback BIGINT DEFAULT 0)
RETURNS BIGINT LANGUAGE sql STABLE AS $$
  SELECT COALESCE((SELECT coin_price FROM public.nt_shop_prices WHERE item_key = p_key), p_fallback);
$$;

CREATE OR REPLACE FUNCTION public._nt_shop_item_on(p_key TEXT)
RETURNS BOOLEAN LANGUAGE sql STABLE AS $$
  SELECT COALESCE((SELECT enabled FROM public.nt_shop_prices WHERE item_key = p_key), TRUE);
$$;

-- اقتصادِ فرانت‌اند: قیمت ادامه + روشن/خاموش بودنش (از همان جدول قیمت‌ها)
CREATE OR REPLACE FUNCTION public._nt_shop_economy()
RETURNS JSONB LANGUAGE sql STABLE AS $$
  SELECT jsonb_build_object(
    'shieldCoinPrice', GREATEST(1, public._nt_shop_price('shield', 1800)),
    'reviveCoinPrice', GREATEST(0, public._nt_shop_price('revive', 250)),
    'reviveEnabled', public._nt_shop_item_on('revive'),
    'magnetCoinPrices', jsonb_build_array(
      GREATEST(1, public._nt_shop_price('magnet1', 3500)), GREATEST(1, public._nt_shop_price('magnet2', 7000)), GREATEST(1, public._nt_shop_price('magnet3', 12000))),
    'powerCoinPrices', jsonb_build_object(
      'slowmo',    GREATEST(1, public._nt_shop_price('power:slowmo', 2200)),
      'doubleGem', GREATEST(1, public._nt_shop_price('power:doubleGem', 2600)),
      'nitro',     GREATEST(1, public._nt_shop_price('power:nitro', 3000)),
      'shockwave', GREATEST(1, public._nt_shop_price('power:shockwave', 3200)),
      'ghost',     GREATEST(1, public._nt_shop_price('power:ghost', 3600))),
    'upgradeCoinPrices', jsonb_build_object(
      'slowmo',    jsonb_build_array(GREATEST(1, public._nt_shop_price('upgrade:slowmo:1', 1800)),    GREATEST(1, public._nt_shop_price('upgrade:slowmo:2', 4200)),    GREATEST(1, public._nt_shop_price('upgrade:slowmo:3', 8500))),
      'doubleGem', jsonb_build_array(GREATEST(1, public._nt_shop_price('upgrade:doubleGem:1', 2000)), GREATEST(1, public._nt_shop_price('upgrade:doubleGem:2', 4600)), GREATEST(1, public._nt_shop_price('upgrade:doubleGem:3', 9200))),
      'nitro',     jsonb_build_array(GREATEST(1, public._nt_shop_price('upgrade:nitro:1', 2200)),     GREATEST(1, public._nt_shop_price('upgrade:nitro:2', 5000)),     GREATEST(1, public._nt_shop_price('upgrade:nitro:3', 10000))),
      'ghost',     jsonb_build_array(GREATEST(1, public._nt_shop_price('upgrade:ghost:1', 2100)),     GREATEST(1, public._nt_shop_price('upgrade:ghost:2', 4800)),     GREATEST(1, public._nt_shop_price('upgrade:ghost:3', 9600)))),
    -- قلم‌هایی که سازنده خاموش کرده: فروشگاه بازیکن آن‌ها را نشان نمی‌دهد
    'disabledItems', COALESCE((SELECT jsonb_agg(item_key) FROM public.nt_shop_prices WHERE NOT enabled), '[]'::jsonb)
  );
$$;

CREATE OR REPLACE FUNCTION public.nt_revive(p_token TEXT, p_client_run_id TEXT DEFAULT '')
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  live JSONB := public._nt_live();
  price BIGINT;
  rid TEXT := left(COALESCE(p_client_run_id, ''), 80);
  used INTEGER;
BEGIN
  IF COALESCE((live->'economy'->>'reviveEnabled')::boolean, TRUE) = FALSE THEN
    RETURN jsonb_build_object('error', 'ادامهٔ بازی در حال حاضر غیرفعال است');
  END IF;
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, '')) FOR UPDATE;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;

  used := CASE WHEN COALESCE(rec.revive_run, '') = rid THEN COALESCE(rec.revive_count, 0) ELSE 0 END;
  IF used >= 2 THEN RETURN jsonb_build_object('error', 'برای این بازی بیشتر نمی‌توانی ادامه بدهی'); END IF;

  price := GREATEST(0, COALESCE((public.nt_shop_prices_json()->>'revive')::bigint, 250));
  IF rec.coins < price THEN
    RETURN jsonb_build_object('error', 'سکه کافی نداری', 'need', price - rec.coins, 'price', price);
  END IF;

  UPDATE public.nt_players SET coins = coins - price, revive_run = rid, revive_count = used + 1, last_seen_at = NOW()
  WHERE id = rec.id RETURNING * INTO rec;
  INSERT INTO public.nt_wallet_ledger (player_id, currency, amount, reason, meta)
  VALUES (rec.id, 'coins', -price, 'revive', jsonb_build_object('runId', rid, 'times', used + 1));
  RETURN jsonb_build_object('ok', TRUE, 'cost', price, 'timesLeft', 2 - (used + 1), 'player', public._nt_player_json(rec));
END;
$$;

-- ─────────────────────────────────────────────────────────────────────────────
-- ۱۰-۵) ★ رمز و نام کاربری سخت‌گیرانه (قانون در سرور هم اجرا می‌شود)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public._nt_password_error(p_password TEXT)
RETURNS TEXT LANGUAGE sql IMMUTABLE AS $$
  SELECT CASE
    WHEN COALESCE(p_password, '') = '' THEN 'رمز را وارد کن'
    WHEN length(p_password) < 8 THEN 'رمز باید حداقل ۸ کاراکتر باشد'
    WHEN p_password !~ '[0-9]' THEN 'رمز باید حداقل یک عدد داشته باشد'
    WHEN p_password !~ '[a-z]' THEN 'رمز باید حداقل یک حرف کوچک انگلیسی (a-z) داشته باشد'
    WHEN p_password !~ '[A-Z]' THEN 'رمز باید حداقل یک حرف بزرگ انگلیسی (A-Z) داشته باشد'
    WHEN p_password ~ '^\s|\s$' THEN 'رمز نباید با فاصله شروع یا تمام شود'
    ELSE NULL
  END;
$$;

CREATE OR REPLACE FUNCTION public._nt_username_error(p_username TEXT)
RETURNS TEXT LANGUAGE sql IMMUTABLE AS $$
  SELECT CASE
    WHEN COALESCE(p_username, '') = '' THEN 'شناسه (ID) را وارد کن'
    WHEN length(p_username) < 4 THEN 'شناسه باید حداقل ۴ کاراکتر باشد'
    WHEN length(p_username) > 20 THEN 'شناسه نباید بیشتر از ۲۰ کاراکتر باشد'
    WHEN p_username !~ '^[a-z0-9._]+$' THEN 'شناسه فقط حرف کوچک انگلیسی، عدد، نقطه و زیرخط می‌تواند باشد'
    WHEN p_username !~ '[a-z]' THEN 'شناسه نباید فقط عدد باشد؛ حداقل یک حرف لازم است'
    WHEN p_username ~ '^[_\.]' OR p_username ~ '[_\.]$' THEN 'شناسه نمی‌تواند با نقطه یا زیرخط شروع یا تمام شود'
    ELSE NULL
  END;
$$;

CREATE OR REPLACE FUNCTION public._nt_name_error(p_name TEXT, p_self BIGINT DEFAULT NULL)
RETURNS TEXT LANGUAGE sql STABLE AS $$
  SELECT CASE
    WHEN COALESCE(trim(p_name), '') = '' THEN 'نام نمایشی را وارد کن'
    WHEN length(trim(p_name)) < 3 THEN 'نام نمایشی باید حداقل ۳ حرف باشد'
    WHEN length(trim(p_name)) > 24 THEN 'نام نمایشی نباید بیشتر از ۲۴ حرف باشد'
    WHEN trim(p_name) ~ '^[-_.,!?*#@%$^&()=+\[\]{}/:;"''<>|~` ]+$' THEN 'نام نمایشی باید حداقل یک حرف یا عدد داشته باشد'
    WHEN trim(p_name) ~ '^\s' OR trim(p_name) ~ '\s{2,}' THEN 'نام نمایشی فاصلهٔ اضافی دارد'
    WHEN EXISTS (SELECT 1 FROM public.nt_players q
                  WHERE lower(trim(q.player_name)) = lower(trim(p_name))
                    AND (p_self IS NULL OR q.id <> p_self)) THEN 'این نام نمایشی قبلاً گرفته شده؛ یکی دیگر انتخاب کن'
    ELSE NULL
  END;
$$;

-- گارد سروری: ثبت‌نام و تغییر نام/شناسهٔ تکراری یا بی‌قاعده هرگز ذخیره نمی‌شود
CREATE OR REPLACE FUNCTION public._nt_players_guard()
RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE err TEXT;
BEGIN
  IF TG_OP = 'INSERT' OR NEW.username IS DISTINCT FROM OLD.username THEN
    err := public._nt_username_error(lower(trim(NEW.username)));
    IF err IS NOT NULL THEN RAISE EXCEPTION 'username: %', err USING ERRCODE = 'check_violation'; END IF;
    IF EXISTS (SELECT 1 FROM public.nt_players q WHERE q.username = lower(trim(NEW.username))
               AND (TG_OP = 'UPDATE' AND q.id = NEW.id) IS NOT TRUE) THEN
      RAISE EXCEPTION 'username: این شناسه قبلاً گرفته شده' USING ERRCODE = 'check_violation';
    END IF;
  END IF;
  IF TG_OP = 'INSERT' OR NEW.player_name IS DISTINCT FROM OLD.player_name THEN
    err := public._nt_name_error(NEW.player_name, CASE WHEN TG_OP = 'UPDATE' THEN NEW.id ELSE NULL END);
    IF err IS NOT NULL THEN RAISE EXCEPTION 'name: %', err USING ERRCODE = 'check_violation'; END IF;
  END IF;
  RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS nt_players_guard ON public.nt_players;
CREATE TRIGGER nt_players_guard BEFORE INSERT OR UPDATE OF username, player_name ON public.nt_players
  FOR EACH ROW EXECUTE FUNCTION public._nt_players_guard();

-- هشِ bcrypt (pgcrypto) + پذیرش رمزهای قدیمی و ارتقای خودکار آن‌ها
CREATE OR REPLACE FUNCTION public._nt_hash_password(p_password TEXT)
RETURNS TEXT LANGUAGE sql VOLATILE SET search_path = public, extensions AS $$
  SELECT crypt(COALESCE(p_password, ''), gen_salt('bf', 10));
$$;

CREATE OR REPLACE FUNCTION public._nt_password_ok(p_hash TEXT, p_password TEXT)
RETURNS BOOLEAN LANGUAGE plpgsql STABLE SET search_path = public, extensions AS $$
DECLARE salt TEXT;
BEGIN
  IF COALESCE(p_hash, '') = '' THEN RETURN FALSE; END IF;
  IF p_hash LIKE '$2%' THEN RETURN crypt(COALESCE(p_password, ''), p_hash) = p_hash; END IF;
  IF p_hash LIKE 'pg$%' THEN
    salt := split_part(p_hash, '$', 2);
    RETURN split_part(p_hash, '$', 3) =
           encode(digest(convert_to(salt || COALESCE(p_password, ''), 'UTF8'), 'sha256'), 'hex');
  END IF;
  RETURN FALSE;
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_set_password(p_token TEXT, p_password TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players; err TEXT;
BEGIN
  err := public._nt_password_error(p_password);
  IF err IS NOT NULL THEN RETURN jsonb_build_object('error', err); END IF;
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  UPDATE public.nt_players SET password_hash = public._nt_hash_password(p_password),
    login_fails = 0, login_locked_until = NULL, last_seen_at = NOW()
  WHERE id = rec.id;
  RETURN jsonb_build_object('ok', TRUE, 'strength', 'strong');
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_register_password(p_token TEXT, p_password TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  RETURN public.nt_set_password(p_token, p_password);
END;
$$;

CREATE OR REPLACE FUNCTION public.nt_login(p_username TEXT, p_password TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players; new_token TEXT; err TEXT;
BEGIN
  err := public._nt_username_error(lower(trim(COALESCE(p_username, ''))));
  IF err IS NOT NULL THEN RETURN jsonb_build_object('error', err); END IF;
  SELECT * INTO rec FROM public.nt_players WHERE username = lower(trim(p_username)) FOR UPDATE;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'شناسه یا رمز اشتباه است'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'حساب مسدود است'); END IF;
  IF rec.login_locked_until IS NOT NULL AND rec.login_locked_until > NOW() THEN
    RETURN jsonb_build_object('error', 'به‌خاطر چند تلاش ناموفق، ورود تا چند دقیقه قفل است');
  END IF;
  IF COALESCE(rec.password_hash, '') = '' THEN
    RETURN jsonb_build_object('error', 'برای این حساب هنوز رمزی ثبت نشده؛ از تنظیمات بازی رمز بگذار');
  END IF;
  IF NOT public._nt_password_ok(rec.password_hash, p_password) THEN
    UPDATE public.nt_players SET login_fails = login_fails + 1,
      login_locked_until = CASE WHEN login_fails + 1 >= 6 THEN NOW() + INTERVAL '10 minutes' ELSE login_locked_until END
    WHERE id = rec.id;
    RETURN jsonb_build_object('error', 'شناسه یا رمز اشتباه است');
  END IF;
  new_token := 'ntzp_' || encode(gen_random_bytes(24), 'hex');
  UPDATE public.nt_players
  SET token_hash = public._nt_sha256(new_token), login_fails = 0, login_locked_until = NULL,
      -- رمزهای قدیمی (sha256) همین‌جا به bcrypt ارتقا پیدا می‌کنند
      password_hash = CASE WHEN rec.password_hash LIKE 'pg$%' THEN public._nt_hash_password(p_password) ELSE rec.password_hash END,
      last_seen_at = NOW()
  WHERE id = rec.id RETURNING * INTO rec;
  RETURN jsonb_build_object('token', new_token, 'player', public._nt_player_json(rec));
END;
$$;

-- سازنده: بازنشانی رمز کاربر (همین قوانین، رمز پیش‌فرض ضعیف نیست)
CREATE OR REPLACE FUNCTION public.nt_admin_reset_password(p_username TEXT, p_new_password TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players; err TEXT;
BEGIN
  err := public._nt_password_error(p_new_password);
  IF err IS NOT NULL THEN RETURN jsonb_build_object('error', err); END IF;
  UPDATE public.nt_players SET password_hash = public._nt_hash_password(p_new_password),
    login_fails = 0, login_locked_until = NULL
  WHERE username = lower(trim(COALESCE(p_username, ''))) RETURNING * INTO rec;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'کاربر پیدا نشد'); END IF;
  RETURN jsonb_build_object('ok', TRUE, 'username', rec.username);
END;
$$;

-- ─────────────────────────────────────────────────────────────────────────────
-- ۱۰-۶) ★ قیمت‌های منصفانه‌تر — فقط مقادیری که هنوز «پیش‌فرض قدیمی» هستند عوض می‌شوند
--         (دست‌کاری دستیِ تو در پنل سازنده حفظ می‌شود) و درآمد سکه کمی بالا می‌رود.
CREATE OR REPLACE FUNCTION public._nt_coin_catalog()
RETURNS JSONB LANGUAGE sql IMMUTABLE AS $$
  -- کاتالوگ ۵۰ توپ — از ۱.۹.۰ یک‌سومِ قیمت قبلی
  SELECT jsonb_object_agg(key, GREATEST(0, round(((value)::numeric / 3.0) / 50) * 50))
  FROM jsonb_each_text('{"shahab":0,"neon":1200,"toofan":1500,"shafagh":1500,"azar":1750,"sayeh":2000,"azhdaha":2400,"raad":2800,
    "almas":3200,"kahroba":3600,"yashm":4200,"yaghoot":4000,"annab":4800,"firooze":5600,"lajevard":6400,
    "zomorod":7000,"almas-siah":7600,"donbaleh":8400,"maura":9600,"pulse":10500,"yakh":11000,"quantum":12000,
    "holo":13500,"ayeneh":15000,"godazeh":16000,"crystal":16500,"atashfeshan":18000,"yakhzad":19500,
    "saeqeh":21000,"mahtab":22500,"kahkeshan":22500,"kosuf":24000,"sahabi":26000,"abarnova":28000,"titan":30000,
    "talaei":31000,"carbon":32000,"platinum":34000,"uranium":36000,"radium":38000,"magnet":40000,"laser":42000,
    "plasma":42500,"gamma":45000,"zeus":50000,"siahchale":55000,"ghoghnoos-talaei":60000,"ghoghnoos":67500,
    "cyber":82500,"manshoor":100000}'::jsonb);
$$;

-- جدول قیمت توپ‌ها: ردیف‌هایی که هنوز برابر پیش‌فرض قدیمی بودند به یک‌سوم می‌رسند
WITH old(key, v) AS (SELECT k, (value)::bigint FROM jsonb_each_text('{"shahab":0,"neon":1200,"toofan":1500,"shafagh":1500,"azar":1750,"sayeh":2000,"azhdaha":2400,"raad":2800,
    "almas":3200,"kahroba":3600,"yashm":4200,"yaghoot":4000,"annab":4800,"firooze":5600,"lajevard":6400,
    "zomorod":7000,"almas-siah":7600,"donbaleh":8400,"maura":9600,"pulse":10500,"yakh":11000,"quantum":12000,
    "holo":13500,"ayeneh":15000,"godazeh":16000,"crystal":16500,"atashfeshan":18000,"yakhzad":19500,
    "saeqeh":21000,"mahtab":22500,"kahkeshan":22500,"kosuf":24000,"sahabi":26000,"abarnova":28000,"titan":30000,
    "talaei":31000,"carbon":32000,"platinum":34000,"uranium":36000,"radium":38000,"magnet":40000,"laser":42000,
    "plasma":42500,"gamma":45000,"zeus":50000,"siahchale":55000,"ghoghnoos-talaei":60000,"ghoghnoos":67500,
    "cyber":82500,"manshoor":100000}'::jsonb) AS e(k, value))
UPDATE public.nt_ball_prices b SET coin_price = round((o.v::numeric / 3.0) / 50) * 50, updated_at = NOW()
FROM old o WHERE b.ball_id = o.key AND b.coin_price = o.v;

UPDATE public.nt_shop_prices SET coin_price = n.p, updated_at = NOW()
FROM (VALUES ('shield', 1800), ('magnet1', 3500), ('magnet2', 7000), ('magnet3', 12000),
             ('power:slowmo', 2200), ('power:doubleGem', 2600), ('power:nitro', 3000), ('power:shockwave', 3200), ('power:ghost', 3600),
             ('upgrade:slowmo:1', 1800), ('upgrade:slowmo:2', 4200), ('upgrade:slowmo:3', 8500),
             ('upgrade:doubleGem:1', 2000), ('upgrade:doubleGem:2', 4600), ('upgrade:doubleGem:3', 9200),
             ('upgrade:nitro:1', 2200), ('upgrade:nitro:2', 5000), ('upgrade:nitro:3', 10000),
             ('upgrade:ghost:1', 2100), ('upgrade:ghost:2', 4800), ('upgrade:ghost:3', 9600)) AS n(k, p)
WHERE nt_shop_prices.item_key = n.k AND nt_shop_prices.coin_price > n.p
  AND nt_shop_prices.coin_price IN (4200, 8000, 18000, 34000, 6000, 7200, 8800, 9600, 11000,
                                   5200, 12000, 24000, 6600, 15000, 30000, 7000, 16000, 32000, 14000, 28000, 8500, 19000, 36000);

UPDATE public.nt_boxes SET coin_cost = n.c, key_cost = n.k, updated_at = NOW()
FROM (VALUES ('bronze', 500::bigint, 1), ('silver', 1400::bigint, 1), ('gold', 3200::bigint, 2), ('mythic', 7000::bigint, 3)) AS n(t, c, k)
WHERE nt_boxes.tier = n.t AND nt_boxes.coin_cost IN (600, 1800, 5200, 15000);

-- الماسِ کلید جعبه و هدیهٔ خوش‌آمد
UPDATE public.nt_key_config SET diamond_price = 18, updated_at = NOW() WHERE diamond_price = 25;
UPDATE public.nt_box_pay SET diamond_cost = 25, updated_at = NOW() WHERE diamond_cost = 40;
UPDATE public.nt_config SET welcome_coins_bonus = 1500 WHERE welcome_coins_bonus = 500;

-- نرخ درآمد سکه: کمیاب‌تر از قبلِ ۱.۸.۶ ولی نه آن‌قدر که خریدها غیرممکن شود
DO $$
DECLARE eco JSONB;
BEGIN
  SELECT payload->'economy' INTO eco FROM public.nt_live_config WHERE id = 1;
  IF COALESCE((eco->>'coinsPerMeter')::numeric, 0.05) = 0.05 THEN
    UPDATE public.nt_live_config
    SET payload = jsonb_set(COALESCE(payload, '{}'::jsonb), '{economy}',
          COALESCE(payload->'economy', '{}'::jsonb) || jsonb_build_object(
            'coinsPerMeter', 0.12, 'coinsPerGem', 3, 'coinsPerNearMiss', 3,
            'coinsPerStage', 60, 'recordBonus', 1.35, 'dailyBonus', 300)),
        updated_at = NOW()
    WHERE id = 1;
  END IF;
END $$;

-- ─────────────────────────────────────────────────────────────────────────────
-- ۱۰-۷) ★ دسترسی‌ها (از نو، تا توابع این بخش هم قفل شوند)
--       همهٔ توابع نورتاز از PUBLIC/anon/authenticated گرفته می‌شود؛ service_role همه را دارد؛
--       فقط توابعی که خودِ بازی صدا می‌زند برای بازیکن باز است.
DO $$
DECLARE
  r RECORD;
  player_rpcs TEXT[] := ARRAY[
    'nt_bootstrap', 'nt_check_username', 'nt_register', 'nt_me', 'nt_patch_me',
    'nt_run_start', 'nt_run_finish', 'nt_shop_buy', 'nt_claim_reward', 'nt_leaderboard',
    'nt_messages', 'nt_claim_message', 'nt_send_feedback',
    'nt_login', 'nt_set_password', 'nt_register_password',
    'nt_sync_wallet', 'nt_box_open', 'nt_box_open_paid', 'nt_box_keys_fix',
    'nt_buy_key', 'nt_buy_shield_coins', 'nt_buy_magnet_coins', 'nt_buy_power_coins',
    'nt_store_order', 'nt_report_error',
    -- ۱.۹.۰
    'nt_live_version', 'nt_revive', 'nt_voice_list', 'nt_voice_get', 'nt_logout', 'nt_delete_account',
    '_nt_password_error', '_nt_username_error', '_nt_name_error'
  ];
BEGIN
  FOR r IN
    SELECT p.oid::regprocedure::text AS sig, p.proname AS name
    FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.prokind = 'f' AND (p.proname LIKE 'nt\_%' OR p.proname LIKE '\_nt\_%')
  LOOP
    EXECUTE 'REVOKE ALL ON FUNCTION ' || r.sig || ' FROM PUBLIC, anon, authenticated';
    EXECUTE 'GRANT EXECUTE ON FUNCTION ' || r.sig || ' TO service_role';
    IF r.name = ANY(player_rpcs) THEN
      EXECUTE 'GRANT EXECUTE ON FUNCTION ' || r.sig || ' TO anon, authenticated';
    END IF;
  END LOOP;
END $$;

GRANT SELECT, UPDATE ON public.nt_live_stamp TO anon, authenticated, service_role;
ALTER TABLE public.nt_live_stamp ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS nt_live_stamp_read ON public.nt_live_stamp;
CREATE POLICY nt_live_stamp_read ON public.nt_live_stamp FOR SELECT TO anon, authenticated, service_role USING (TRUE);
DROP POLICY IF EXISTS nt_live_stamp_bump ON public.nt_live_stamp;
CREATE POLICY nt_live_stamp_bump ON public.nt_live_stamp FOR UPDATE TO anon, authenticated, service_role USING (id = 1) WITH CHECK (id = 1);
GRANT ALL ON TABLE public.nt_voice_notes TO service_role;

-- ============================================================================
--  نورتاز ۱.۹.۲ — اصلاح «پیام‌های قبلی و سکه‌ها» + خروج از حساب و حذف حساب
--  (این بخش روی هر نصب قبلی ۱.۷.x تا ۱.۹.۰ هم بدون پاک‌شدن داده اجرا می‌شود)
-- ============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
--  ۱۱-۱) ★ پیام‌های قبلی دیده نمی‌شدند
--        تا ۱.۹.۰ فقط اعلان‌های همگانیِ بعد از (تاریخ ثبت‌نام بازیکن − ۱۴ روز) برمی‌گشتند؛
--        پس پیام‌های قدیمی‌تر برای بازیکن اصلاً نمایش داده نمی‌شدند. حالا همهٔ اعلان‌های
--        همگانی و همهٔ پیام‌های شخصی برمی‌گردند (تا ۲۰۰ مورد، جدیدترین اول).
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.nt_messages(p_token TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  rows_json JSONB;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  SELECT COALESCE(jsonb_agg(obj), '[]'::jsonb) INTO rows_json FROM (
    SELECT jsonb_build_object(
      'id', m.id,
      'kind', m.kind,
      'title', m.title,
      'body', m.body,
      'sender', m.sender,
      -- هدیهٔ اعلان‌های همگانیِ قدیمی (قبل از ثبت‌نام بازیکن) قابل دریافت نیست؛ وگرنه هر بازیکن جدید
      -- می‌توانست هدیهٔ همهٔ پیام‌های خوش‌آمد قبلی را بگیرد.
      'giftGems', CASE WHEN m.kind = 'broadcast' AND m.created_at < rec.created_at - INTERVAL '14 days'
                       THEN NULL ELSE NULLIF(m.gift_gems, 0) END,
      'to', m.to_username,
      'claimed', EXISTS (SELECT 1 FROM public.nt_message_claims c WHERE c.message_id = m.id AND c.player_id = rec.id),
      'createdAt', to_char(m.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')
    ) AS obj
    FROM public.nt_messages m
    WHERE m.kind = 'broadcast'
       OR (m.kind = 'direct' AND m.to_username = rec.username)
    ORDER BY m.created_at DESC LIMIT 200
  ) q;
  RETURN jsonb_build_object('items', rows_json);
END;
$$;

-- ۱۱-۱-ب) دریافت هدیهٔ اعلان‌های همگانیِ قدیمی (قبل از ثبت‌نام بازیکن) روی سرور هم بسته شد.
CREATE OR REPLACE FUNCTION public.nt_claim_message(p_token TEXT, p_message_id TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  msg public.nt_messages;
  ins_id BIGINT;
  g INTEGER;
BEGIN
  SELECT * INTO rec FROM public.nt_players WHERE token_hash = public._nt_sha256(COALESCE(p_token, ''));
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  IF rec.banned THEN RETURN jsonb_build_object('error', 'banned'); END IF;
  SELECT * INTO msg FROM public.nt_messages WHERE id = p_message_id;
  IF msg.id IS NULL OR (msg.kind = 'direct' AND msg.to_username <> rec.username) OR msg.gift_gems <= 0
     OR (msg.kind = 'broadcast' AND msg.created_at < rec.created_at - INTERVAL '14 days') THEN
    RETURN jsonb_build_object('error', 'not_found');
  END IF;
  INSERT INTO public.nt_message_claims (message_id, player_id) VALUES (msg.id, rec.id)
  ON CONFLICT (message_id, player_id) DO NOTHING RETURNING id INTO ins_id;
  IF ins_id IS NULL THEN RETURN jsonb_build_object('error', 'duplicate'); END IF;

  g := LEAST(100000, msg.gift_gems);
  UPDATE public.nt_players SET wallet = wallet + g, last_seen_at = NOW() WHERE id = rec.id RETURNING * INTO rec;
  RETURN jsonb_build_object('gems', g, 'player', public._nt_player_json(rec));
END;
$$;

-- ─────────────────────────────────────────────────────────────────────────────
--  ۱۱-۲) ★ خروج از حساب: توکن این دستگاه روی سرور باطل می‌شود.
--        ورود دوباره فقط با شناسه و رمز (nt_login) ممکن است.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.nt_logout(p_token TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE rec public.nt_players;
BEGIN
  SELECT * INTO rec FROM public.nt_players
   WHERE token_hash = public._nt_sha256(COALESCE(p_token, '')) FOR UPDATE;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  UPDATE public.nt_players
     SET token_hash = public._nt_sha256('revoked:' || encode(gen_random_bytes(24), 'hex')),
         login_fails = 0, login_locked_until = NULL, last_seen_at = NOW()
   WHERE id = rec.id;
  RETURN jsonb_build_object('ok', TRUE);
END;
$$;

-- ─────────────────────────────────────────────────────────────────────────────
--  ۱۱-۳) ★ حذف کامل و غیرقابل‌بازگشت حساب
--        رکوردها، دریافت‌ها، پیام‌های صوتی و فیدبک‌های کاربر با ON DELETE CASCADE پاک می‌شوند؛
--        پیام‌های شخصیِ ارسال‌شده برای او هم حذف می‌شوند تا چیزی از او نماند.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.nt_delete_account(p_token TEXT)
RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE
  rec public.nt_players;
  uname TEXT;
BEGIN
  SELECT * INTO rec FROM public.nt_players
   WHERE token_hash = public._nt_sha256(COALESCE(p_token, '')) FOR UPDATE;
  IF rec.id IS NULL THEN RETURN jsonb_build_object('error', 'unauthorized'); END IF;
  uname := rec.username;
  DELETE FROM public.nt_messages WHERE kind = 'direct' AND to_username = uname;
  DELETE FROM public.nt_players WHERE id = rec.id;
  RETURN jsonb_build_object('ok', TRUE, 'username', uname);
END;
$$;

-- ─────────────────────────────────────────────────────────────────────────────
--  ۱۱-۴) گزارش کمکی: اگر سکه‌ها در پنل سازنده صفر دیده می‌شوند، این پرس‌وجو وضعیت واقعی را نشان می‌دهد
-- ─────────────────────────────────────────────────────────────────────────────
-- SELECT username, coins, wallet, box_keys, wallet_migrated, last_seen_at FROM public.nt_players ORDER BY last_seen_at DESC LIMIT 50;

-- ============================================================================
--  پایان: حذف ابزار موقت، تازه‌سازی کش PostgREST و گزارش نهایی
-- ============================================================================
DROP FUNCTION IF EXISTS public._nt_drop_overloads(TEXT[]);

NOTIFY pgrst, 'reload schema';

SELECT
  '✅ موفقیت — نورتاز 1.9.2 کامل نصب شد' AS "وضعیت",
  (SELECT count(*) FROM pg_tables WHERE schemaname = 'public' AND tablename LIKE 'nt\_%') AS "جدول‌ها",
  (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND (p.proname LIKE 'nt\_%' OR p.proname LIKE '\_nt\_%')) AS "توابع",
  (SELECT count(*) FROM (
     SELECT p.proname FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
     WHERE n.nspname = 'public' AND (p.proname LIKE 'nt\_%' OR p.proname LIKE '\_nt\_%')
     GROUP BY p.proname HAVING count(*) > 1) d) AS "توابع تکراری (باید ۰ باشد)",
  (SELECT count(*) FROM public.nt_players) AS "بازیکنان",
  (SELECT COALESCE(sum(coins), 0) FROM public.nt_players) AS "مجموع سکه‌ها";
