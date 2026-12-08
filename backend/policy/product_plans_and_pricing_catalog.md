---
doc_id: CAT-PRD-006
title: Product Plans, Pricing, Invoices & Payment Status Reference
version: 1.0
effective_date: 2026-12-08
owner: Product Management & Billing Operations
audience: Support Agents, AI Support Assistant
classification: Internal – Customer-facing facts may be quoted
supersedes: none (new document)
---

# Product Plans, Pricing, Invoices & Payment Status Reference (CAT-PRD-006)

> **Placeholder notice:** "Lumora", all plan names, prices, limits, and feature lists below are illustrative. Replace them with the company's real catalog before production use. The agent must quote ONLY values found in this document, never from memory or guesswork. If a value is missing, say it cannot be confirmed and offer a human follow-up.

## 1. Purpose & Scope
This document is the single source of truth for answering informational tickets: plans, pricing, billing dates, invoices, payment statuses, features, and plan comparisons. It complements:
- `POL-BIL-001` (refund/credit rules)
- `SOP-SYN-002` (payment/subscription reconciliation)
- `GUI-COM-005` (how to word replies)
- `POL-SEC-004` (identity binding and redaction)
- `RUN-TEC-003` (technical errors)

## 2. Ticket Type Routing Table
| # | Ticket category | Example question | Primary source | Needs authenticated data lookup? | Write actions allowed? |
|---|---|---|---|---|---|
| 1 | Subscription information | "What subscription plan am I using?" | §6, live `subscriptions` row | Yes | No |
| 2 | Pricing inquiry | "How much does the Pro plan cost?" | §3 | No (public facts) | No |
| 3 | Billing policy | "When will I be charged again?" | §7, `POL-BIL-1.4` | Yes (for personal date) | No |
| 4 | Refund policy | "What is your refund policy?" | `POL-BIL-001` §1.6 summary | No for general; Yes for specific payment | Only via `POL-BIL-1.3` |
| 5 | Invoice inquiry | "How can I download my invoice?" | §8 | Yes (to confirm invoice exists) | No |
| 6 | Account information | "Is my account currently active?" | §9 | Yes | No |
| 7 | Payment inquiry | "What are the possible payment statuses?" | §10 | No for definitions; Yes for "my payment" | No (sync per `SOP-SYN-002` only) |
| 8 | General product inquiry | "What features are available?" | §4 | No | No |
| 9 | Technical FAQ | "How do I resolve a login issue?" | §11, `RUN-TEC-003` | Sometimes | No |
| 10 | Plan comparison | "Difference between Starter and Pro?" | §5 | No | No |

**General rule:** Questions about public facts (price, features, policy wording) need no customer lookup. Questions about "my" plan, date, invoice, status, or payment require the authenticated `customer_id` (`POL-SEC-4.1`). If a ticket mixes both (e.g., "Should I upgrade from my current plan to Pro?"), answer the public part and look up the personal part.

## 3. Plan Pricing (USD, excl. applicable taxes)
| Plan | Monthly | Annual (billed once per year) | Annual saving | Free trial |
|---|---|---|---|---|
| Starter | $9.99 / month | $99.00 / year | ~17% | 14 days, no card required |
| Pro | $29.99 / month | $299.00 / year | ~17% | 14 days, card required |
| Business | $79.99 / month (per workspace) | $799.00 / year | ~17% | Contact sales |
| Enterprise | Custom | Custom | Custom | Contact sales |

Pricing rules:
1. Prices exclude VAT/GST/sales tax. Tax is calculated at checkout based on billing country and appears as a separate invoice line.
2. Prices are shown in USD. Other currencies, where offered, are converted at checkout; the invoiced `amount_cents` and `currency` are authoritative.
3. Price changes apply at the **next renewal** after at least 30 days' notice by email. Mid-cycle price changes are never applied.
4. Promotional codes apply to the first billing period only unless the promotion states otherwise. The agent must not invent, extend, or create discount codes.
5. The agent must never promise a discount, price match, or custom quote. Refer such requests to Sales (Business/Enterprise) or a human agent.

## 4. Feature Overview (General Product Inquiry)
| Capability | Starter | Pro | Business | Enterprise |
|---|---|---|---|---|
| Projects / workspaces | 3 | Unlimited | Unlimited | Unlimited |
| Team seats included | 1 | 5 | 25 | Custom |
| Additional seats | Not available | $6 / seat / month | $5 / seat / month | Contracted |
| Storage | 5 GB | 100 GB | 1 TB | Custom |
| Monthly API calls | 1,000 | 50,000 | 500,000 | Custom |
| Dashboards & reports | Basic | Advanced | Advanced + scheduled exports | Advanced + custom |
| Integrations | 3 | 25 | 100 | Unlimited + custom |
| Data export (CSV/JSON) | Yes | Yes | Yes | Yes |
| Single sign-on (SAML) | No | No | Add-on | Included |
| Audit logs | No | 30 days | 1 year | Custom retention |
| Support channel | Email | Email + chat | Email + chat + phone | Dedicated manager |
| Support tier code (`customers.tier`) | `standard` | `pro` | `pro` | `vip` |

Rules:
- Quote only rows that appear above. If the customer asks about an unlisted feature, say it cannot be confirmed and offer to connect them with the team.
- Never describe unreleased or roadmap features as available.
- The mapping to `customers.tier` is used for SLA/priority under `POL-SEC-4.3`. Do not disclose tier codes to customers; refer to them by plan name.

## 5. Plan Comparison Guidance (e.g., Starter vs Pro)
When asked to compare plans:
1. Lead with the two or three differences most relevant to the customer's stated need, then offer the full table.
2. Use a worked comparison, for example:
   - **Starter → Pro:** price rises from $9.99 to $29.99 per month (+$20.00). The customer gains unlimited projects (vs 3), 5 seats (vs 1), 100 GB storage (vs 5 GB), 50× the API calls (50,000 vs 1,000), advanced dashboards, and chat support.
3. Be neutral. Do not pressure or upsell. State trade-offs honestly (e.g., Starter is sufficient for single users with light usage).
4. For **upgrades**: effective immediately; the customer is charged the prorated difference for the remainder of the current cycle (see §7.3).
5. For **downgrades**: effective at the next renewal; the customer keeps current-plan access until `current_period_end`. Data above the lower plan's limits becomes read-only (not deleted) for 30 days.
6. Agents cannot change plans in this workflow unless a plan-change tool is explicitly provided. Otherwise direct the customer to **Settings → Billing → Change plan**.

## 6. Subscription Information (Customer's Current Plan)
Retrieve from `subscriptions` for the authenticated `customer_id` only. Report:
- Plan name and billing interval (e.g., "Pro, billed monthly").
- Status in plain language (see §6.1).
- Current period start/end and next renewal date.
- Price per cycle as stored (`amount_cents`, `currency`).
- Whether cancellation is scheduled (`cancel_at_period_end = true`).

### 6.1 Subscription Status Glossary
| `subscriptions.status` | Customer-facing wording | Access |
|---|---|---|
| `trialing` | "You're on a free trial that ends on {date}." | Full plan access |
| `active` | "Your subscription is active." | Full |
| `payment_pending` | "We're confirming your latest payment." | Per `SOP-SYN-2.1`; investigate if older than 15 minutes |
| `past_due` | "Your last payment didn't go through." | Limited after 7-day grace period |
| `canceled` (with future `current_period_end`) | "Your subscription is canceled and stays active until {date}." | Full until period end |
| `canceled` (past `current_period_end`) | "Your subscription has ended." | None |
| `paused` | "Your subscription is paused." | Read-only |
| `expired` | "Your trial or subscription has expired." | None |

## 7. Billing Dates & Billing Policy Questions

### 7.1 When will I be charged again?
1. Read `current_period_end` and `status` from the verified subscription row.
2. If `status = 'active'` and `cancel_at_period_end = false`: the next charge occurs on `current_period_end` for the stored amount (plus tax).
3. If `cancel_at_period_end = true`: no further charge; access ends on `current_period_end`.
4. If `trialing`: the first charge occurs on trial end if a card is on file.
5. If `past_due`: state that a retry is scheduled (see §7.4).
6. Always state the date in the customer's account time zone with the zone name, and note that the charge may take up to 24 hours to appear on the bank statement.

### 7.2 Billing Cycle Rules
- Monthly plans renew on the same calendar day each month. If the day does not exist (e.g., the 31st), renewal occurs on the last day of that month.
- Annual plans renew on the purchase anniversary.
- Customers are emailed a renewal reminder 7 days before annual renewals and 3 days before monthly renewals.

### 7.3 Proration
- Upgrades are prorated: `credit for unused days of old plan` is applied against `cost of remaining days on new plan`.
- Downgrades and cancellations are not prorated (see `POL-BIL-1.4`).
- Seat additions are prorated; seat removals take effect at the next renewal.

### 7.4 Failed Payment Retry Schedule
| Attempt | Timing after due date | Customer notice |
|---|---|---|
| 1 | Day 0 (original attempt) | Email on failure |
| 2 | Day 3 | Email |
| 3 | Day 5 | Email + in-app banner |
| 4 (final) | Day 7 | Email warning of restriction |
| Result | Day 7 unpaid | Subscription `past_due`, access limited; cancelled at Day 30 |

## 8. Invoice Inquiries
1. Invoices are generated automatically for every successful charge and every refund (credit note).
2. **To download:** Settings → Billing → Invoice history → select invoice → "Download PDF". Invoices are available for 7 years.
3. Invoices can be emailed to additional recipients via Settings → Billing → Billing contacts.
4. Invoice numbering format: `INV-{YYYY}-{6 digits}`; credit notes: `CN-{YYYY}-{6 digits}`.
5. Editable fields after issue: none. A corrected invoice is issued as a credit note plus a new invoice. Billing details (company name, address, tax ID) can be updated for **future** invoices in Settings.
6. If the customer cannot see an invoice: check `invoices` for the authenticated `customer_id`. If the payment is `succeeded` at the gateway but the invoice is missing or unpaid, treat it as a sync issue per `SOP-SYN-002`.
7. Agents must not email invoices to addresses other than the one verified on the account (`POL-SEC-4.1`).
8. Never expose internal invoice IDs, table names, or raw payloads (`POL-SEC-4.2`).

## 9. Account Information ("Is my account active?")
Answer from `customers.account_status` and `subscriptions.status`:
| `account_status` | Customer-facing answer |
|---|---|
| `active` | "Your account is active." Add subscription status if relevant. |
| `suspended` | "Your account is currently suspended." If `subscriptions.status = 'past_due'`, explain the unpaid invoice and the update-payment-method path per `RUN-TEC-3.1`. |
| `locked` | "Your account is temporarily locked after several sign-in attempts. It unlocks automatically after 15 minutes." |
| `fraud_flagged` | **Never disclose.** Say: "Your account requires manual review by our specialist team," and escalate (`POL-SEC-4.2`, `POL-SEC-4.4`). |
| `closed` | "Your account has been closed." Offer reactivation guidance if within 30 days. |

## 10. Payment Statuses
### 10.1 Payment Status Definitions (Payment Inquiry)
| Status | Meaning (customer wording) | Money moved? | Refundable? |
|---|---|---|---|
| `pending` | Authorization hold; the bank has reserved funds but not collected them. Auto-releases in 3–5 business days if not captured. | No | No refund needed |
| `processing` | Payment is being settled by the processor. | In transit | Wait for settlement |
| `succeeded` | Payment completed. | Yes | Per `POL-BIL-1.2/1.3` |
| `failed` | Bank or card declined the payment. | No | Not applicable |
| `canceled` | Payment was canceled before capture. | No | Not applicable |
| `refunded` | Fully refunded. | Returned | Already refunded |
| `partially_refunded` | Part of the amount returned. | Partially returned | Remaining balance only |
| `disputed` | Customer's bank has opened a chargeback. | Held by bank | **Blocked** (`POL-BIL-1.2`); do not mention the internal flag; say it is under review |
| `refund_pending` | A refund was issued and is settling (5–7 business days). | In transit | Already in progress |

### 10.2 Common Payment Failure Reasons (Customer-Safe)
Insufficient funds, expired card, bank declined (contact your bank), incorrect billing address, 3-D Secure authentication not completed. Never speculate beyond what the gateway decline code safely allows.

## 11. Technical FAQ Quick Answers
(Authoritative details in `RUN-TEC-003`.)
| Question | Answer |
|---|---|
| "I can't log in." | Check for repeated failed attempts: after 5, the account locks for 15 minutes. Then use "Forgot password" on the sign-in page. Agents cannot view or reset passwords. |
| "It says payment required but I paid." | The page may be showing outdated information. Once billing is confirmed in sync, log out and back in, or hard-refresh (Ctrl/Cmd + Shift + R). |
| "SSO won't work." | Escalate to L2 Technical Support. |
| "The site seems down." | Check active incidents first (`RUN-TEC-3.3`). Do not give ETAs unless published. |
| "I didn't get my email." | Check spam/junk folder, verify the address on the account, and wait 15 minutes; offer re-send if verified. |

## 12. Content Boundaries for Informational Answers
- Never give legal, tax, or accounting advice. Refer to the customer's advisor and to the invoice for tax details.
- Never confirm information about another customer or organization.
- If a customer's question cannot be answered from this document or a verified lookup, say so plainly and offer to escalate. Do not guess.

## 13. Revision History
| Version | Date | Change |
|---|---|---|
| 1.0 | 2026-12-08 | Initial release covering ten supported ticket categories |
