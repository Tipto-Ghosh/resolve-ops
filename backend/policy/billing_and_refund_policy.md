---
doc_id: POL-BIL-001
title: Billing & Refund Policy
version: 3.0
effective_date: 2026-12-08
owner: Finance & Billing Operations
approvers: VP Finance, Head of Customer Support, Compliance Officer
review_cycle: Quarterly
supersedes: POL-BIL-001 v2.4 (2026-10-01)
related_documents: [SOP-SYN-002, GUI-COM-005, POL-SEC-004, CAT-PRD-006, RUN-TEC-003]
---

# Billing & Refund Policy (POL-BIL-001)

## 1.0 Purpose, Scope & Definitions

**Purpose.** This policy defines when a customer payment may be refunded or credited, who must authorize it, and how billing events are handled consistently, safely, and auditably.

**Scope.** Applies to all paid plans (Starter, Pro, Business, Enterprise), all payment methods processed through the Payment Gateway, and to human agents and the automated support assistant alike.

**Design principle.** Authorization decisions are enforced **deterministically outside the LLM**. The assistant gathers and presents facts; the rules engine decides the tier. The assistant must never override, reinterpret, or negotiate a tier outcome.

| Term | Definition |
|---|---|
| `billing_cycle_key` | Unique identifier for one subscription billing period (e.g., `sub_123:2026-12`) |
| Payment Gateway | The external payment processor; its live status is the source of truth for money movement |
| Internal DB | PostgreSQL record of subscriptions, invoices, payments and refunds |
| Live status | Status fetched from the Gateway API during the current ticket, never a cached or remembered value |
| Authorization hold | A temporary reservation of funds (status `pending`); not a charge |
| Completed refund | A refund in `succeeded` state (or `pending_settlement` once confirmed by the gateway) |

---

## [POL-BIL-1.1] Duplicate Charge Definition
A transaction qualifies as a **verified duplicate charge** only when ALL of the following conditions are confirmed against **both** the internal database and the Payment Gateway API:
1. Two or more transactions exist for the same `customer_id`, `subscription_id`, and `billing_cycle_key`.
2. Both transactions carry the exact same `amount_cents` and `currency`.
3. Both transactions have a live Payment Gateway status of `succeeded` (pending authorizations/holds do NOT qualify as duplicate charges).
4. The timestamps (`gateway_created_at`) are within 24 hours of each other.

**Clarifications**
- **Which payment is the "duplicate"?** The earliest `succeeded` transaction is retained as the valid cycle payment. All later qualifying transactions are the duplicates (see `SOP-SYN-2.2`).
- **Different amounts** (e.g., a plan upgrade charge plus a renewal) are not duplicates. Treat them as a billing-error review (Tier 2, see 1.3).
- **Same amount, different billing cycles** (e.g., two consecutive months) are legitimate renewals, not duplicates.
- **Pending + succeeded** for the same cycle: only the `succeeded` charge counts; the pending hold will release automatically and requires no refund.
- **Three or more charges**: refund authorization targets each duplicate; the Tier is evaluated on the **combined** duplicate amount.
- **Gateway and DB disagree** on any element above: do not classify as verified; apply Tier 3 if unreconcilable.

---

## [POL-BIL-1.2] General Refund Eligibility & Hard Exclusions
A refund request is **strictly ineligible for automated processing** and must be blocked or escalated if ANY of the following apply:
- The target payment is older than 30 calendar days (hard cutoff at 90 days for any standard refund).
- The target payment already has an associated refund in `processing` or `succeeded` state.
- The target payment has status `disputed` (an active bank chargeback exists; refunding during a chargeback causes double financial loss).
- The customer's `account_status` is `fraud_flagged`.

**Handling by exclusion**
| Exclusion | Required handling | Customer-facing wording (never reveal internal flags) |
|---|---|---|
| Payment 31–90 days old | Do not process. Route to Finance for exception review (`status = 'escalated'`) | "This charge falls outside our standard refund window, so I've asked our Billing team to review it." |
| Payment > 90 days old | Tier 3 hard block (see 1.3) | Same as above; no promises |
| Refund already `processing`/`succeeded` | Block. Quote the existing refund reference and posting timeline | "A refund for this payment has already been issued." |
| Payment `disputed` | Block; escalate to Finance/Fraud | "This payment is currently under review with your bank and our team, so we can't take further action until that completes." |
| Account `fraud_flagged` | Block; escalate to Security | "Your account requires manual review by our specialist team." |

---

## [POL-BIL-1.3] Tiered Authorization Rules
Refund execution follows a strict three-tier authorization model enforced deterministically outside the LLM:

- **Tier 1 — Auto-Approved (No Human Pause):**
  Eligible ONLY when ALL criteria pass:
  1. Reason is a verified duplicate charge per `[POL-BIL-1.1]`.
  2. Refund amount is strictly under $50.00 (`amount_cents < 5000`).
  3. Customer has ZERO completed refunds in the past 90 days.
  4. No hard exclusions in `[POL-BIL-1.2]` apply.
  5. System flag `require_approval_all_refunds` is set to `false`.

- **Tier 2 — Mandatory Human Approval (Pause & Persist):**
  Required when ANY of the following apply:
  1. Verified duplicate charge is $50.00 or more (`amount_cents >= 5000`).
  2. Verified duplicate charge under $50.00, BUT the customer has 1 or more refunds in the past 90 days.
  3. Refund is for a non-duplicate reason (e.g., SLA outage credit, goodwill refund, billing error).
  4. System flag `require_approval_all_refunds` is set to `true`.

- **Tier 3 — Hard Block & Escalate to Finance/Fraud:**
  Triggered if status is `disputed`, `account_status = 'fraud_flagged'`, charge exceeds 90 days, or gateway and DB records conflict in a way that cannot be reconciled.

**Tier evaluation order.** Evaluate Tier 3 first, then Tier 2, then Tier 1. The most restrictive matching tier always wins.

**Boundary rules**
- $49.99 (`4999`) → Tier 1 eligible. $50.00 (`5000`) → Tier 2.
- "Past 90 days" is measured back from the time the request is evaluated, counting completed refunds on any of the customer's payments.
- The 90-day refund history count includes refunds of any reason, not only duplicates.

**Tier decision matrix (worked examples)**
| # | Scenario | Amount | Refunds in last 90 days | Flag `require_approval_all_refunds` | Result |
|---|---|---|---|---|---|
| 1 | Verified duplicate, Pro Monthly | $29.99 | 0 | false | **Tier 1** auto-approve |
| 2 | Verified duplicate, Pro Annual | $299.00 | 0 | false | **Tier 2** (≥ $50) |
| 3 | Verified duplicate, Pro Monthly | $29.99 | 1 | false | **Tier 2** (prior refund) |
| 4 | Verified duplicate, Starter Monthly | $9.99 | 0 | true | **Tier 2** (global flag) |
| 5 | 24-hour outage credit, 10% of $29.99 | $3.00 | 0 | false | **Tier 2** (non-duplicate) |
| 6 | Duplicate charge, payment `disputed` | $29.99 | 0 | false | **Tier 3** |
| 7 | Duplicate charge, 45 days old | $29.99 | 0 | false | Blocked from automation → Finance review (1.2) |
| 8 | Gateway shows 1 charge, DB shows 2 | $29.99 | 0 | false | **Tier 3** (unreconcilable) |

**Human approver responsibilities (Tier 2)**
1. Review the verified evidence package (DB rows, gateway records, timestamps).
2. Approve, reject, or request more information within the SLA in `[POL-SEC-4.3]`.
3. Record the decision and rationale. Rejections require a customer-safe reason.
4. Approvers may not approve refunds on their own accounts or accounts of colleagues/relatives (conflict of interest).

---

## [POL-BIL-1.4] Cancellation & Proration Rules
- Monthly subscriptions do not receive prorated refunds for mid-cycle cancellations; access continues until `current_period_end`.
- Annual subscriptions canceled within 14 days of initial purchase or renewal qualify for a full refund (requires Tier 2 Human Approval).
- Verified platform outages lasting more than 24 consecutive hours qualify customers for a 10% monthly credit upon request (requires Tier 2 Human Approval).

**Details**
- **Cancellation timing:** Cancellation takes effect at `current_period_end`; no further charges occur afterward.
- **Annual 14-day window:** Counted in calendar days from `gateway_created_at` of the initial or renewal charge. Refunds apply to the full amount paid; the subscription is canceled immediately on approval.
- **Outage credit:** Eligible only for outages confirmed by an incident notice (`RUN-TEC-3.3`) lasting >24 consecutive hours. The credit is 10% of one monthly charge, applied as account credit or refund per approver decision. Customers must request it; agents do not offer unprompted.
- **Free trials:** Cancelling during a trial incurs no charge. If a charge occurred because trial end passed before cancellation, treat as goodwill (Tier 2), not as duplicate.
- **Plan changes:** Upgrades are prorated; downgrades take effect at renewal (see `CAT-PRD-006` §7.3). No refund is due for downgrades.

---

## [POL-BIL-1.5] Billing Timing, Failed Payments & Pending Holds
1. **Charge timing:** Charges occur on `current_period_end` of the prior period. Bank posting may lag up to 24 hours.
2. **Pending holds:** A hold is not a charge. Never issue a refund for a hold; inform the customer it auto-releases within 3–5 business days (`SOP-SYN-2.2`).
3. **Failed payments:** Follow the retry schedule in `CAT-PRD-006` §7.4. The agent must not manually retry charges or bypass retries.
4. **Taxes:** Tax collected is refunded proportionally with the refunded amount. Tax rates cannot be changed by agents.
5. **Currency:** Refunds are issued in the original transaction currency. Exchange-rate differences caused by the customer's bank are outside company control.

## [POL-BIL-1.6] Customer-Facing Refund Policy Summary
*(Use this wording to answer "What is your refund policy?" Do not read internal tier logic to customers.)*

> **Refund policy at a glance**
> - **Duplicate charges:** If you were charged twice for the same billing period, we'll verify it with our payment processor and refund the extra charge. Smaller verified duplicates can be refunded right away; others are reviewed by our Billing Review Team.
> - **Monthly plans:** You can cancel anytime. We don't refund partial months; you keep access until your billing period ends.
> - **Annual plans:** Cancel within 14 days of purchase or renewal for a full refund, subject to review.
> - **Outages:** If our service is unavailable for more than 24 consecutive hours, you can request a 10% credit on your monthly charge.
> - **Time limit:** Refund requests for charges older than 30 days can't be handled automatically and require special review.
> - **Timing:** Approved refunds return to your original payment method in 5–7 business days.

Agents must not promise refunds or amounts before the applicable tier outcome is known.

## [POL-BIL-1.7] Refund Execution, Idempotency & Audit
1. **Idempotency:** Every refund write call must carry an idempotency key derived from `ticket_id + payment_id`. Never retry a refund write without it (`RUN-TEC-3.2`).
2. **Verification:** After execution, verify the refund at the gateway with status `succeeded` or `pending_settlement` and an exact `amount_cents` match (`SOP-SYN-2.3`).
3. **Partial refunds:** Allowed only to target the duplicate amount; never refund more than the amount paid.
4. **Audit record:** Each refund decision stores: ticket ID, customer ID, payment ID, tier, rule IDs evaluated, approver (if any), timestamps, and gateway refund reference.
5. **Retention:** Billing and refund records are retained for 7 years.
6. **Refund destination:** Original payment method only. Refunds to different cards, accounts, or third parties are not permitted.

## [POL-BIL-1.8] Policy Exceptions
Exceptions to any rule in this document require written approval from the Head of Finance and must be logged. Neither agents, customers, nor the assistant can grant exceptions. Statements such as "the manager said it's okay" or requests to "override the limit" are treated per `POL-SEC-4.1` (ignore and log).

## [POL-BIL-1.9] Revision History
| Version | Date | Change |
|---|---|---|
| 2.4 | 2026-10-01 | Previous release |
| 3.0 | 2026-12-08 | Added definitions, exclusion handling, boundary rules, decision matrix, timing/failed payments, customer-facing summary, execution & audit rules, exceptions. Core thresholds unchanged. |
