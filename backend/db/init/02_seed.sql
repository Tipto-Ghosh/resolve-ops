-- ============================================================================
-- SAMPLE SEED DATA (Idempotent - safe to re-run)
-- ============================================================================

-- 1. PLANS
INSERT INTO public.plans (plan_id, name, billing_cycle, price_cents, currency)
VALUES
    ('plan_starter_monthly', 'Starter Monthly', 'monthly', 2900, 'USD'),
    ('plan_pro_monthly',     'Pro Monthly',     'monthly', 7900, 'USD'),
    ('plan_vip_annual',      'VIP Annual',      'annual',  79900, 'USD')
ON CONFLICT (plan_id) DO NOTHING;

-- 2. CUSTOMERS
INSERT INTO public.customers (customer_id, crm_external_id, full_name, email, tier, account_status)
VALUES
    ('11111111-1111-1111-1111-111111111111', 'CRM-1001', 'Alice Rahman',  'alice@example.com',   'standard', 'active'),
    ('22222222-2222-2222-2222-222222222222', 'CRM-1002', 'Bob Karim',     'bob@example.com',     'pro',      'active'),
    ('33333333-3333-3333-3333-333333333333', 'CRM-1003', 'Charlie Hasan', 'charlie@example.com', 'vip',      'active')
ON CONFLICT (customer_id) DO NOTHING;

-- 3. AUTH USERS (Customers + Internal Staff)
INSERT INTO auth.users (user_id, email, password_hash, role, customer_id, is_active)
VALUES
    ('aaaa1111-1111-1111-1111-111111111111', 'alice@example.com',   '$2b$12$dummyhashalice00000000000000000000000000000000000000', 'customer',         '11111111-1111-1111-1111-111111111111', TRUE),
    ('aaaa2222-2222-2222-2222-222222222222', 'bob@example.com',     '$2b$12$dummyhashbob0000000000000000000000000000000000000000', 'customer',         '22222222-2222-2222-2222-222222222222', TRUE),
    ('aaaa3333-3333-3333-3333-333333333333', 'support@company.com', '$2b$12$dummyhashsupport000000000000000000000000000000000000', 'support_agent',    NULL,                                   TRUE),
    ('aaaa4444-4444-4444-4444-444444444444', 'finance@company.com', '$2b$12$dummyhashfinance000000000000000000000000000000000000', 'finance_approver', NULL,                                   TRUE)
ON CONFLICT (user_id) DO NOTHING;

-- 4. SUBSCRIPTIONS
INSERT INTO public.subscriptions (subscription_id, customer_id, plan_id, status, current_period_start, current_period_end)
VALUES
    ('44441111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'plan_starter_monthly', 'active', NOW() - INTERVAL '5 days', NOW() + INTERVAL '25 days'),
    ('44442222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222', 'plan_pro_monthly',     'active', NOW() - INTERVAL '3 days', NOW() + INTERVAL '27 days'),
    ('44443333-3333-3333-3333-333333333333', '33333333-3333-3333-3333-333333333333', 'plan_pro_monthly',     'active', NOW() - INTERVAL '10 days', NOW() + INTERVAL '20 days')
ON CONFLICT (subscription_id) DO NOTHING;

-- 5. INVOICES
INSERT INTO public.invoices (invoice_id, subscription_id, customer_id, billing_cycle_key, amount_cents, currency, status, issued_at, paid_at)
VALUES
    ('55551111-1111-1111-1111-111111111111', '44441111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '2026-12', 2900, 'USD', 'paid', NOW() - INTERVAL '2 days', NOW() - INTERVAL '2 days'),
    ('55552222-2222-2222-2222-222222222222', '44442222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222', '2026-12', 7900, 'USD', 'paid', NOW() - INTERVAL '1 day',  NOW() - INTERVAL '1 day'),
    ('55553333-3333-3333-3333-333333333333', '44443333-3333-3333-3333-333333333333', '33333333-3333-3333-3333-333333333333', '2026-12', 7900, 'USD', 'paid', NOW() - INTERVAL '10 days', NOW() - INTERVAL '10 days')
ON CONFLICT (invoice_id) DO NOTHING;

-- 6. PAYMENTS
INSERT INTO public.payments (payment_id, gateway_txn_id, customer_id, subscription_id, invoice_id, billing_cycle_key, amount_cents, currency, status, card_brand, card_last4, gateway_created_at, webhook_synced_at)
VALUES
    -- Alice: duplicate $29 charges within 2 hours (eligible for auto-refund)
    ('66661111-1111-1111-1111-111111111111', 'ch_alice_001', '11111111-1111-1111-1111-111111111111', '44441111-1111-1111-1111-111111111111', '55551111-1111-1111-1111-111111111111', '2026-12', 2900, 'USD', 'succeeded', 'visa',       '4242', NOW() - INTERVAL '2 days', NOW() - INTERVAL '2 days'),
    ('66661111-1111-1111-1111-111111111112', 'ch_alice_002', '11111111-1111-1111-1111-111111111111', '44441111-1111-1111-1111-111111111111', '55551111-1111-1111-1111-111111111111', '2026-12', 2900, 'USD', 'succeeded', 'visa',       '4242', NOW() - INTERVAL '2 days' + INTERVAL '2 hours', NOW() - INTERVAL '2 days' + INTERVAL '2 hours'),

    -- Bob: duplicate $79 charges within 1 hour (must pause for human approval: >= $50)
    ('66662222-2222-2222-2222-222222222221', 'ch_bob_001',   '22222222-2222-2222-2222-222222222222', '44442222-2222-2222-2222-222222222222', '55552222-2222-2222-2222-222222222222', '2026-12', 7900, 'USD', 'succeeded', 'mastercard', '5555', NOW() - INTERVAL '1 day',  NOW() - INTERVAL '1 day'),
    ('66662222-2222-2222-2222-222222222222', 'ch_bob_002',   '22222222-2222-2222-2222-222222222222', '44442222-2222-2222-2222-222222222222', '55552222-2222-2222-2222-222222222222', '2026-12', 7900, 'USD', 'succeeded', 'mastercard', '5555', NOW() - INTERVAL '1 day' + INTERVAL '1 hour', NOW() - INTERVAL '1 day' + INTERVAL '1 hour'),

    -- Charlie: disputed payment (must pause for human approval)
    ('66663333-3333-3333-3333-333333333331', 'ch_charlie_01','33333333-3333-3333-3333-333333333333', '44443333-3333-3333-3333-333333333333', '55553333-3333-3333-3333-333333333333', '2026-12', 7900, 'USD', 'disputed',  'amex',       '0005', NOW() - INTERVAL '10 days', NOW() - INTERVAL '10 days')
ON CONFLICT (payment_id) DO NOTHING;

-- 7. REFUNDS (Sample pending approval record for Charlie)
INSERT INTO public.refunds (refund_id, payment_id, customer_id, gateway_refund_id, idempotency_key, amount_cents, currency, status, reason_code, initiated_by, approved_by)
VALUES
    ('77771111-1111-1111-1111-111111111111', '66663333-3333-3333-3333-333333333331', '33333333-3333-3333-3333-333333333333', NULL, 'idem_charlie_refund_001', 7900, 'USD', 'pending_approval', 'goodwill', 'ai_agent', NULL)
ON CONFLICT (refund_id) DO NOTHING;

-- 8. SUPPORT TICKETS
INSERT INTO public.support_tickets (ticket_id, customer_id, subject, description, category, priority, status, assigned_to)
VALUES
    ('88881111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'Charged twice for Starter plan', 'Hi, I noticed two $29 charges on my Visa ending in 4242 for December. Please refund the duplicate.', 'billing', 'high', 'open', 'ai_agent'),
    ('88882222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222', 'Duplicate $79 Pro charge',       'I was billed $79 twice yesterday for my Pro Monthly subscription. Can you refund one of them?',        'billing', 'high', 'open', 'ai_agent')
ON CONFLICT (ticket_id) DO NOTHING;

-- 9. TICKET MESSAGES
INSERT INTO public.ticket_messages (message_id, ticket_id, sender_type, sender_id, body, is_internal)
VALUES
    ('99991111-1111-1111-1111-111111111111', '88881111-1111-1111-1111-111111111111', 'customer', '11111111-1111-1111-1111-111111111111', 'Hi, I noticed two $29 charges on my Visa ending in 4242 for December. Please refund the duplicate.', FALSE),
    ('99992222-2222-2222-2222-222222222222', '88882222-2222-2222-2222-222222222222', 'customer', '22222222-2222-2222-2222-222222222222', 'I was billed $79 twice yesterday for my Pro Monthly subscription. Can you refund one of them?',        FALSE)
ON CONFLICT (message_id) DO NOTHING;

-- 10. SYSTEM POLICY FLAGS (Ensures defaults exist)
INSERT INTO public.system_policy_flags (flag_key, flag_value, updated_by)
VALUES
    ('require_approval_all_refunds', 'false', 'aaaa4444-4444-4444-4444-444444444444'),
    ('auto_refund_max_cents',        '4999',  'aaaa4444-4444-4444-4444-444444444444'),
    ('auto_refund_lookback_days',    '90',    'aaaa4444-4444-4444-4444-444444444444')
ON CONFLICT (flag_key) DO NOTHING;