---
doc_id: SOP-SYN-002
title: Subscription & Payment State Reconciliation SOP
version: 2.0
effective_date: 2026-12-08
owner: Platform Engineering & Billing Ops
supersedes: SOP-SYN-002 v1.8 (2026-09-15)
related_documents: [POL-BIL-001, POL-SEC-004, GUI-COM-005, RUN-TEC-003, CAT-PRD-006]
---

# Subscription & Payment Sync SOP (SOP-SYN-002)

## [SOP-SYN-2.0] Purpose, Scope & Systems of Record
**Purpose.** To define the exact sequence for diagnosing and correcting mismatches between what the Payment Gateway shows (money movement) and what the platform shows (subscription access, invoices).

**Scope.** Any ticket involving: a charge with no access, a stuck `payment_pending` state, a suspected duplicate charge, a missing/unpaid invoice, or a customer asking for the status of a payment.

**Systems of record**
| Data | Source of truth | Notes |
|---|---|---|
| Whether money was collected/refunded | **Payment Gateway API (live)** | Always fetched fresh; never cached |
| Subscription access state | Customer Subscription API | Updated via force-sync |
| Historical records, tickets | PostgreSQL (`subscriptions`, `invoices`, `payments`, `refunds`, `support_tickets`) | Updated by webhooks and the platform |

If the gateway and DB conflict, the **gateway wins for money facts**, but the conflict itself must be reconciled or escalated (see 2.5).

**Prerequisites before starting**
1. Authenticated `customer_id` is present (`POL-SEC-4.1`).
2. Active incident check completed (`RUN-TEC-3.3`). During a confirmed P1 outage, classify as `outage` and do not run remediation that depends on degraded services.
3. Ticket contains no unresolved Tier-3 or escalation triggers (`POL-SEC-4.4`).

---

## [SOP-SYN-2.1] Diagnosing `payment_pending` Mismatches
Customers frequently report being charged while their dashboard still displays `payment_pending`. Common root causes:
1. **Dropped Webhook:** The payment gateway captured funds (`succeeded`), but the asynchronous webhook failed to update `public.subscriptions` and `public.invoices`.
2. **Client Retry Storm:** The customer refreshed or re-submitted checkout while the first charge was settling, producing two settled gateway charges while the subscription record stalled on the initial pending state.

**Additional recognized causes**
3. **Authorization hold only:** The bank displays a pending hold that never converted to a charge (no refund required).
4. **Stale session token:** Backend is already `active`, but the browser still shows a cached state (`ERR_SUB_402`; see `RUN-TEC-3.2`).
5. **Delayed settlement:** Payment is `processing` and will settle shortly; typically resolves within 15 minutes.

**Symptom → likely cause**
| Customer says | Likely cause |
|---|---|
| "I was charged but still see Payment Pending" | Dropped webhook (1) |
| "I was charged twice" | Retry storm (2) or genuine duplicate |
| "My bank shows a charge but you say nothing happened" | Authorization hold (3) |
| "I paid but it says Payment Required" | Stale token (4) after sync |

---

## [SOP-SYN-2.2] Mandatory Reconciliation Sequence
When a customer reports a billing or payment-pending issue, execute in this exact order:
1. Query PostgreSQL (`subscriptions`, `invoices`, `payments`, `refunds`) scoped strictly to the authenticated `customer_id`.
2. Query the live Payment Gateway API for all transactions matching the customer and billing cycle.
3. **Compare states:**
   - If the gateway shows ONLY `pending` authorization holds and 0 `succeeded` charges: do NOT issue a refund. Inform the customer that temporary holds auto-release in 3–5 business days.
   - If the gateway shows 1 `succeeded` charge and `subscriptions.status = 'payment_pending'`: call the Customer Subscription API to force-sync the subscription to `active` and mark the invoice `paid`.
   - If the gateway shows 2 or more `succeeded` charges for the same `billing_cycle_key`:
     a. Retain the earliest `succeeded` transaction as the valid cycle payment.
     b. Sync the subscription to `active` via the Customer Subscription API.
     c. Target ONLY the duplicate transaction(s) for the refund authorization workflow under `[POL-BIL-1.3]`.

**Do not skip or reorder steps.** In particular, never issue or request a refund before the gateway query is complete.

### 2.2.1 Decision table
| DB `subscriptions.status` | Gateway `succeeded` count | Gateway other | Action |
|---|---|---|---|
| `payment_pending` | 0 | ≥1 `pending` hold | No refund. Explain hold release (3–5 business days). Keep ticket open or resolve with information |
| `payment_pending` | 0 | none | No charge exists. Advise retry of checkout; check for failed payment reason (`CAT-PRD-006` §10.2) |
| `payment_pending` | 1 | any | Force-sync to `active`; mark invoice `paid`; advise log out/in if `ERR_SUB_402` |
| `payment_pending` | ≥2 | any | Retain earliest; sync `active`; start refund workflow for duplicates |
| `active` | 1 | any | Informational; no sync needed. Confirm to customer |
| `active` | ≥2 | any | Duplicate refund workflow only; do not alter subscription |
| `past_due` | ≥1 (new payment) | any | Sync to `active`; mark outstanding invoice `paid` |
| any | any | Gateway 5xx | Retry read twice with backoff; if persistent → escalate (`POL-SEC-4.4` #3) |
| any | DB vs gateway conflict | — | Section 2.5 |

### 2.2.2 Worked numerical example
*Customer on Pro Monthly ($29.99 USD), `billing_cycle_key = sub_abc:2026-12`.*
1. DB: subscription `payment_pending`; one invoice `open` for 2999 cents; one payment row.
2. Gateway: two `succeeded` charges, `ch_A` at 10:02:11 and `ch_B` at 10:02:49, both 2999 USD.
3. Verification (`POL-BIL-1.1`): same customer/subscription/cycle ✔, same amount/currency ✔, both `succeeded` ✔, 38 seconds apart ✔ → **verified duplicate**.
4. Retain `ch_A`. Sync subscription to `active`. Mark invoice `paid`.
5. Refund target: `ch_B`, 2999 cents. Refund history (90 days): 0. Amount < 5000, flag false → **Tier 1** auto-approve.
6. Execute refund with idempotency key, verify at gateway, send confirmation (`GUI-COM-5.2`).

*Variation:* an Annual plan duplicate of $299.00 → amount ≥ 5000 → **Tier 2**; subscription is synced immediately, refund waits for human approval, and the email follows `GUI-COM-5.3`.

---

## [SOP-SYN-2.3] Closed-Loop Verification Protocol
A billing or sync ticket MUST NOT be marked `resolved` until all verification checks succeed:
1. Re-query the Customer Subscription API to verify `status == 'active'`.
2. If a refund was executed, re-query the Payment Gateway API to verify the refund record exists with status `succeeded` or `pending_settlement` and matches the exact `amount_cents`.
3. Confirm the local `support_tickets` record is updated with the verified `resolution_summary` and `status = 'resolved'` (or `awaiting_approval` if paused at a Tier 2 gate).
4. Send the customer confirmation email via the Email API only AFTER steps 1–3 pass.

**Failure handling**
| Failed step | Action |
|---|---|
| 1 (subscription not `active`) | Retry sync once with idempotency key; if still failing, escalate to L2 Technical Support |
| 2 (refund missing or amount mismatch) | Do not send confirmation; escalate to Billing Ops with both amounts |
| 3 (ticket update fails) | Retry; if persistent, escalate; do not email |
| 4 (email fails) | Retry up to 2 times; log `EMAIL_DELIVERY_FAILED`; ticket stays `resolved` only if the customer can see the update in-app, otherwise `pending_customer_notice` |

**Resolution summary format** (stored in `support_tickets.resolution_summary`):
`Root cause: {cause}. Actions: {sync/refund/info}. Verified: {subscription active; refund ref}. Customer notified: {timestamp}.` Contains no sensitive data beyond masked values.

---

## [SOP-SYN-2.4] Informational Ticket Handling (No Remediation Required)
For informational ticket categories, no reconciliation is needed unless the customer reports a discrepancy. Use this lookup guide:

| Ticket category | Data needed | Procedure |
|---|---|---|
| Subscription information | `subscriptions` row | Read plan, interval, status, `current_period_end`, price |
| Pricing inquiry | none (public) | Answer from `CAT-PRD-006` §3 |
| Billing policy (next charge) | `subscriptions` row | Report `current_period_end`; check `cancel_at_period_end` |
| Refund policy (general) | none | Use `POL-BIL-1.6` |
| Invoice inquiry | `invoices` row | Confirm invoice exists; give download path; if missing and gateway shows `succeeded`, run 2.2 |
| Account information | `customers.account_status` | Use `CAT-PRD-006` §9; never reveal flags |
| Payment inquiry | `payments` + gateway | Define statuses; if specific payment, report live gateway status |
| General product inquiry | none | `CAT-PRD-006` §4 |
| Technical FAQ | depends | `RUN-TEC-003` |
| Plan comparison | none (+ current plan optional) | `CAT-PRD-006` §5 |

**Rule:** If an informational question reveals a billing discrepancy (e.g., "What is my plan? I was charged but it says pending"), switch to the full reconciliation sequence (2.2).

## [SOP-SYN-2.5] Unreconcilable Conflicts
Conflict examples: DB records two payments but the gateway shows one; gateway shows `succeeded` but the DB shows `failed`; refund exists at the gateway but not in DB.
1. Do not issue any refund or modify records.
2. Take a snapshot of both states (redacted) for the ticket.
3. Set `status = 'escalated'`; route to Billing Ops (`POL-BIL-1.3` Tier 3).
4. Tell the customer a specialist is reviewing to make sure they're billed correctly (`GUI-COM-5.4`).

## [SOP-SYN-2.6] Timing, Idempotency & Retry Guidance
- Wait at least 15 minutes after a charge before diagnosing a `payment_pending` state as a dropped webhook; the webhook may still arrive.
- Force-sync and refund writes require idempotency keys (`ticket_id + operation + payment_id`).
- Read retries: max 2, exponential backoff (e.g., 1 s, 3 s). Persistent failures escalate.
- Never double-sync: always re-read the subscription state before calling sync.

## [SOP-SYN-2.7] Common Pitfalls
- Refunding a pending hold (never needed).
- Refunding the earlier of two charges instead of the later duplicate.
- Marking resolved before reading back state.
- Telling the customer a refund is complete before gateway verification.
- Using the DB alone to declare a duplicate.
- Exposing internal error text to customers.

## [SOP-SYN-2.8] Revision History
| Version | Date | Change |
|---|---|---|
| 1.8 | 2026-09-15 | Previous release |
| 2.0 | 2026-12-08 | Added systems of record, prerequisites, additional causes, decision table, worked example, failure handling, informational ticket procedures, conflict handling, timing guidance |
