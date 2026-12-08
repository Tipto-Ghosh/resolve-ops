-- ============================================================================
-- 1. ISOLATED AUTH SCHEMA (Auth Service ONLY — AI Agent has ZERO access)
-- ============================================================================
CREATE SCHEMA IF NOT EXISTS auth;

CREATE TABLE auth.users (
    user_id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email           VARCHAR(255) UNIQUE NOT NULL,
    password_hash   TEXT NOT NULL,               -- Argon2id / bcrypt hash
    role            VARCHAR(32) NOT NULL CHECK (role IN ('customer', 'support_agent', 'finance_approver', 'admin')),
    customer_id     UUID UNIQUE,                 -- NULL for internal staff
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    failed_attempts INT NOT NULL DEFAULT 0,
    locked_until    TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 2. CORE BUSINESS TABLES (public schema)
-- ============================================================================
CREATE TABLE public.customers (
    customer_id     UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    crm_external_id VARCHAR(64) UNIQUE NOT NULL,
    full_name       VARCHAR(150) NOT NULL,
    email           VARCHAR(255) UNIQUE NOT NULL,
    tier            VARCHAR(20) NOT NULL DEFAULT 'standard' CHECK (tier IN ('standard', 'pro', 'vip')),
    account_status  VARCHAR(24) NOT NULL DEFAULT 'active' CHECK (account_status IN ('active', 'suspended', 'fraud_flagged')),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.plans (
    plan_id         VARCHAR(50) PRIMARY KEY,     -- e.g., 'plan_starter_monthly', 'plan_pro_monthly'
    name            VARCHAR(100) NOT NULL,
    billing_cycle   VARCHAR(20) NOT NULL CHECK (billing_cycle IN ('monthly', 'annual')),
    price_cents     INT NOT NULL CHECK (price_cents >= 0),
    currency        CHAR(3) NOT NULL DEFAULT 'USD'
);

CREATE TABLE public.subscriptions (
    subscription_id      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id          UUID NOT NULL REFERENCES public.customers(customer_id),
    plan_id              VARCHAR(50) NOT NULL REFERENCES public.plans(plan_id),
    status               VARCHAR(24) NOT NULL CHECK (status IN ('active', 'payment_pending', 'past_due', 'canceled')),
    current_period_start TIMESTAMPTZ NOT NULL,
    current_period_end   TIMESTAMPTZ NOT NULL,
    last_synced_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.invoices (
    invoice_id        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    subscription_id   UUID NOT NULL REFERENCES public.subscriptions(subscription_id),
    customer_id       UUID NOT NULL REFERENCES public.customers(customer_id),
    billing_cycle_key VARCHAR(32) NOT NULL,      -- e.g., '2026-12' for monthly cycle matching
    amount_cents      INT NOT NULL,
    currency          CHAR(3) NOT NULL DEFAULT 'USD',
    status            VARCHAR(20) NOT NULL CHECK (status IN ('open', 'paid', 'void', 'uncollectible')),
    issued_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    paid_at           TIMESTAMPTZ
);

CREATE TABLE public.payments (
    payment_id        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    gateway_txn_id    VARCHAR(100) UNIQUE NOT NULL, -- e.g., 'ch_3Qx9a8...'
    customer_id       UUID NOT NULL REFERENCES public.customers(customer_id),
    subscription_id   UUID REFERENCES public.subscriptions(subscription_id),
    invoice_id        UUID REFERENCES public.invoices(invoice_id),
    billing_cycle_key VARCHAR(32) NOT NULL,
    amount_cents      INT NOT NULL CHECK (amount_cents > 0),
    currency          CHAR(3) NOT NULL DEFAULT 'USD',
    status            VARCHAR(24) NOT NULL CHECK (status IN ('pending', 'succeeded', 'failed', 'refunded', 'disputed')),
    card_brand        VARCHAR(20),
    card_last4        CHAR(4),
    gateway_created_at TIMESTAMPTZ NOT NULL,
    webhook_synced_at  TIMESTAMPTZ
);

CREATE TABLE public.refunds (
    refund_id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_id        UUID NOT NULL REFERENCES public.payments(payment_id),
    customer_id       UUID NOT NULL REFERENCES public.customers(customer_id),
    gateway_refund_id VARCHAR(100) UNIQUE,
    idempotency_key   VARCHAR(128) UNIQUE NOT NULL,
    amount_cents      INT NOT NULL CHECK (amount_cents > 0),
    currency          CHAR(3) NOT NULL DEFAULT 'USD',
    status            VARCHAR(24) NOT NULL CHECK (status IN ('pending_approval', 'processing', 'succeeded', 'failed', 'rejected')),
    reason_code       VARCHAR(50) NOT NULL,      -- e.g., 'duplicate_charge', 'service_outage', 'goodwill'
    initiated_by      VARCHAR(64) NOT NULL,      -- 'ai_agent' or internal user_id
    approved_by       UUID,                      -- auth.users.user_id of human approver (NULL if auto-approved)
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at      TIMESTAMPTZ
);

CREATE TABLE public.support_tickets (
    ticket_id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id        UUID NOT NULL REFERENCES public.customers(customer_id),
    subject            VARCHAR(255) NOT NULL,
    description        TEXT NOT NULL,
    category           VARCHAR(32) CHECK (category IN ('billing', 'technical', 'account_access', 'product', 'outage', 'other')),
    priority           VARCHAR(16) NOT NULL DEFAULT 'normal' CHECK (priority IN ('low', 'normal', 'high', 'urgent')),
    status             VARCHAR(32) NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'investigating', 'awaiting_approval', 'awaiting_customer', 'resolved', 'escalated', 'closed')),
    assigned_to        VARCHAR(64),              -- 'ai_agent' or staff user_id
    resolution_summary TEXT,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    resolved_at        TIMESTAMPTZ
);

CREATE TABLE public.ticket_messages (
    message_id   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ticket_id    UUID NOT NULL REFERENCES public.support_tickets(ticket_id),
    sender_type  VARCHAR(20) NOT NULL CHECK (sender_type IN ('customer', 'ai_agent', 'human_agent', 'system')),
    sender_id    VARCHAR(64),
    body         TEXT NOT NULL,
    is_internal  BOOLEAN NOT NULL DEFAULT FALSE, -- TRUE = internal agent/finance note hidden from customer
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 3. RUNTIME POLICY CONFIG (Readable by backend & deterministic policy engine)
-- ============================================================================
CREATE TABLE public.system_policy_flags (
    flag_key    VARCHAR(64) PRIMARY KEY,
    flag_value  TEXT NOT NULL,
    updated_by  UUID,
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO public.system_policy_flags (flag_key, flag_value)
VALUES
    ('require_approval_all_refunds', 'false'),
    ('auto_refund_max_cents', '4999'),
    ('auto_refund_lookback_days', '90')
ON CONFLICT (flag_key) DO NOTHING;