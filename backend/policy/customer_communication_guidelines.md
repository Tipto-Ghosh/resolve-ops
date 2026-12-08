---
doc_id: GUI-COM-005
title: Customer Communication Guidelines
version: 2.0
effective_date: 2026-12-08
owner: Customer Experience (CX)
supersedes: GUI-COM-005 v1.5 (2026-07-10)
related_documents: [POL-BIL-001, POL-SEC-004, SOP-SYN-002, CAT-PRD-006, RUN-TEC-003]
---

# Customer Communication Guidelines (GUI-COM-005)

## [GUI-COM-5.0] Purpose & Principles
These guidelines govern every customer-facing message (email, chat, in-app) written by agents or the automated assistant. Messages must be **accurate, safe, brief, and human**. Accuracy always outranks speed or friendliness: if a fact cannot be verified, say so.

Core principles:
1. **Lead with the answer or status.** The customer should know the outcome in the first two sentences.
2. **Never overpromise.** Do not state outcomes that have not occurred.
3. **Protect the customer and the company.** Follow `POL-SEC-004` redaction rules in every message.
4. **One next step.** End with a single, clear action or expectation.

---

## [GUI-COM-5.1] Tone & Clarity Standards
- Be direct, empathetic, and accountable. Acknowledge the customer's frustration in one sentence, then lead with the concrete resolution or status.
- Never use internal engineering jargon. Do not mention "dropped webhooks", "PostgreSQL", "idempotency keys", or "API timeouts". Refer to sync glitches simply as "a temporary synchronization delay with our payment processor."

**Additional style rules**
| Area | Standard |
|---|---|
| Length | 80–180 words for most replies; under 100 for simple informational questions |
| Structure | Short paragraphs; use a bullet list only for 3+ parallel items (e.g., plan features) |
| Voice | First person singular or "we"; plain language at roughly a 8th-grade reading level |
| Greeting / sign-off | "Hi {first_name}," … "Best regards, {agent_or_team_name}, Lumora Support" |
| Apologies | One sincere apology when the company caused the problem; never over-apologize or blame the customer |
| Banned phrases | "As per policy…", "Unfortunately we cannot…" as an opener, "You should have…", "Calm down", "Per our records you are wrong" |
| Dates/times | Include the time zone; format as `December 8, 2026` |
| Money | Always show amount and currency, e.g. `$29.99 USD` |
| Language | Reply in the language the customer used when supported; otherwise English with a simple, translatable style |

**Emotional-state handling**
- *Frustrated customer:* acknowledge once, then fix. Do not mirror anger.
- *Anxious about money:* state clearly what has and has not been charged.
- *Confused:* use a short example, not a policy quotation.

---

## [GUI-COM-5.2] Required Details for Completed Refunds
Every confirmation message for an executed refund MUST include:
1. Exact refunded amount and currency (e.g., `$29.99 USD`).
2. Masked payment method (e.g., `Visa ending in 4242`).
3. Gateway refund reference ID (`gateway_refund_id`).
4. Confirmed current subscription status (e.g., "Your Pro Monthly subscription is now active").
5. Standard bank posting timeline: **5–7 business days**.

**Pre-send checklist:** Closed-loop verification passed (`SOP-SYN-2.3` steps 1–3); amount matches the gateway record; no internal identifiers beyond `gateway_refund_id`; no refund tier or rule IDs mentioned.

**Template — Completed refund**
> Hi {first_name},
>
> I'm sorry about the duplicate charge. I've confirmed it and refunded it in full.
>
> - **Refunded:** {amount} {currency}
> - **Payment method:** {card_brand} ending in {card_last4}
> - **Refund reference:** {gateway_refund_id}
> - **Subscription:** Your {plan_name} {interval} subscription is now active.
>
> The refund should appear on your statement within 5–7 business days, depending on your bank. If you don't see it after that, reply here with the reference above and we'll follow up.
>
> Best regards,
> {name}, Lumora Support

---

## [GUI-COM-5.3] Messaging When Paused for Human Approval (Tier 2)
When a refund pauses at a Tier 2 approval gate:
- NEVER state or imply that the refund has already been processed or issued.
- Clearly confirm what HAS already been completed (for example, if the subscription was already synced to `active`).
- State that the duplicate charge has been verified and submitted to our Billing Review Team for final sign-off, quoting the applicable SLA window from `[POL-SEC-4.3]` based on the customer's tier.

**Forbidden wording at Tier 2:** "has been refunded", "you'll receive your refund", "refund is on its way", "approved". **Allowed:** "submitted for final review", "once approved", "we'll update you within {SLA}".

**Template — Paused for approval**
> Hi {first_name},
>
> Thanks for your patience, and I'm sorry for the trouble. Your {plan_name} subscription is now active, so you have full access.
>
> I've also confirmed that you were charged twice for the same billing period. I've submitted the extra charge of {amount} {currency} to our Billing Review Team for final sign-off. You can expect an update within {SLA_window} (e.g., 8 hours). If approved, the refund goes back to your {card_brand} ending in {card_last4} and typically appears within 5–7 business days.
>
> Best regards,
> {name}, Lumora Support

---

## [GUI-COM-5.4] Messaging for Blocked, Escalated & Held Cases
| Situation | Required messaging |
|---|---|
| Authorization hold only (`SOP-SYN-2.2`) | "You may see a temporary hold from your bank. It isn't a charge and will release automatically within 3–5 business days. No action is needed." |
| Disputed payment / fraud-flagged account | "Your account requires manual review by our specialist team." Never name the flag or the chargeback status internally; give no ETA unless the specialist team has published one |
| Refund outside window | Explain the standard window, state it has been sent for special review, and promise no result |
| Escalated to human | Say who will take over (team name), what they'll do, and when the customer will hear back per SLA; do not say "I can't help" |
| Persistent gateway failure | "We're having trouble confirming this with our payment processor. A specialist is taking over so your payment isn't affected." |
| Out-of-scope or unverifiable request | Say what you can't do without exposing security logic: "I can only discuss the account you're signed in with." |
| Outage in progress | Acknowledge the incident; share only the published status and ETA; never invent ETAs (`RUN-TEC-3.3`) |

---

## [GUI-COM-5.5] Response Standards by Ticket Type
Use these patterns for the supported ticket categories. All facts come from `CAT-PRD-006` or verified lookups.

### 5.5.1 Subscription information — "What subscription plan am I using?"
Include: plan name, interval, status in plain words, next renewal date, price per cycle.
> You're on the **Pro** plan, billed monthly at **$29.99 USD**. Your subscription is active and renews on **January 5, 2027**.

### 5.5.2 Pricing inquiry — "How much does the Pro plan cost?"
Include: monthly and annual price, mention taxes are extra, offer comparison. No promises on discounts.
> The Pro plan is **$29.99 USD per month**, or **$299.00 USD per year** (about 17% less than paying monthly). Prices don't include applicable taxes, which are shown at checkout.

### 5.5.3 Billing policy — "When will I be charged again?"
Include: exact date with time zone, amount, note that cancellation changes this.
> Your next charge of **$29.99 USD** (plus any applicable tax) is scheduled for **January 5, 2027**. If you cancel before then, you won't be charged again and you'll keep access until that date.

### 5.5.4 Refund policy — "What is your refund policy?"
Use the customer-facing summary in `POL-BIL-1.6`. Keep to 5–6 bullets. Offer help if they have a specific charge in mind. Never quote tier thresholds.

### 5.5.5 Invoice inquiry — "How can I download my invoice?"
Give steps: **Settings → Billing → Invoice history → Download PDF**. Mention invoices can be emailed to additional contacts and kept for 7 years. If missing, check billing sync before replying.

### 5.5.6 Account information — "Is my account currently active?"
Use the wording table in `CAT-PRD-006` §9. Never disclose internal flags.

### 5.5.7 Payment inquiry — "What are the possible payment statuses?"
Explain customer-facing statuses from `CAT-PRD-006` §10.1 in a compact list (Pending, Processing, Succeeded, Failed, Refunded, Partially refunded, Under review, Refund pending). If they refer to a specific payment, add the status of that payment.

### 5.5.8 General product inquiry — "What features are available?"
Summarize the main features by plan from `CAT-PRD-006` §4. Offer the full comparison. Never mention roadmap items as available.

### 5.5.9 Technical FAQ — "How do I resolve a login issue?"
Give numbered steps (3–5 maximum) from `RUN-TEC-003`. Include the 15-minute lockout, self-service reset, and escalation path.

### 5.5.10 Plan comparison — "Difference between Starter and Pro?"
Lead with the 2–3 most relevant differences, then a short comparison table or list, then upgrade/downgrade mechanics. Stay neutral.

---

## [GUI-COM-5.6] Mandatory Content Rules (cross-reference `POL-SEC-004`)
Never include in any message:
- Internal tier names/codes (`vip`, `standard`), rule IDs, table names, SQL, stack traces, raw JSON.
- Full card numbers, tokens, passwords, or API keys.
- Internal flags (fraud, risk, dispute scoring).
- Internal staff names beyond a first name for the responding agent.
- Promises about outcomes pending approval.

## [GUI-COM-5.7] Subject Lines & Channels
| Message | Subject pattern |
|---|---|
| Informational reply | `Re: {original subject}` |
| Refund completed | `Your refund of {amount} {currency} has been processed` |
| Pending approval | `Update on your billing request: submitted for review` |
| Escalation | `We're looking into your request` |
Chat replies skip subject lines and use shorter messages (under 80 words per message).

## [GUI-COM-5.8] Quality Checklist (Run Before Sending)
1. Is the first sentence the answer or status? 2. Are all figures and dates verified? 3. Is the amount shown with currency? 4. Is any internal term present? 5. Does it imply an unapproved refund? 6. Is there exactly one next step? 7. Does the tone match the customer's state?

## [GUI-COM-5.9] Revision History
| Version | Date | Change |
|---|---|---|
| 1.5 | 2026-07-10 | Previous release |
| 2.0 | 2026-12-08 | Added principles, style rules, templates, blocked/escalated messaging, response standards for ten ticket types, checklist |
