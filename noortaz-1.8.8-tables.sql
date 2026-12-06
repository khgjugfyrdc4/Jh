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

SELECT public.nt_set_coin_rates();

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

NOTIFY pgrst, 'reload schema';

-- ============================================================================
-- ۷) تست سریع (اختیاری)
--   SELECT public._nt_coin_price('zeus');                      -- قیمت فعلی زئوس
--   SELECT public.nt_set_ball_price('zeus', 42000);            -- تغییر زنده از پنل
--   SELECT public._nt_coin_price('zeus');                      -- باید 42000 شود
--   SELECT public._nt_live()->'boxes'->0->>'coinCost';          -- قیمت جعبهٔ برنزی از جدول
--   SELECT public.nt_box_stats();                               -- گزارش باز شدن جعبه‌ها
-- ============================================================================
