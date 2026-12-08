---
doc_id: RUN-TEC-003
title: Technical Troubleshooting & Known Incidents Runbook
version: 4.0
effective_date: 2026-12-08
owner: Site Reliability & L2 Technical Support
supersedes: RUN-TEC-003 v3.1 (2026-11-20)
related_documents: [SOP-SYN-002, POL-SEC-004, POL-BIL-001, GUI-COM-005, CAT-PRD-006]
---

# Technical Troubleshooting & Known Incidents Runbook (RUN-TEC-003)

## [RUN-TEC-3.0] Purpose & How to Use This Runbook
This runbook lists known errors, their causes, and the approved response for each. Use it for technical FAQ tickets (e.g., "How do I resolve a login issue?") and for access problems that follow billing events.

**Triage order**
1. Check for an active incident (3.3). If one exists, follow the incident process first.
2. Identify the error code or symptom (3.1, 3.2, 3.4).
3. Apply the listed fix. Do not improvise unlisted fixes.
4. If unresolved after the listed steps, escalate (`POL-SEC-4.4`).
5. Reply per `GUI-COM-5.5.9` without internal jargon.

**Hard limits for agents:** Agents cannot view or reset passwords, change email or payment methods on behalf of customers, or bypass lockouts.

---

## [RUN-TEC-3.1] Account Access & Authentication Issues
- **Error `ERR_AUTH_429` (Account Temporarily Locked):** Triggered after 5 consecutive failed password attempts. Accounts automatically unlock after 15 minutes. Agents cannot manually view or reset passwords; direct the customer to the self-service password reset flow.
- **Error `ERR_SSO_403` (Enterprise SAML/SSO Mismatch):** Indicates an expired IdP certificate or unmapped email domain. Escalate immediately to L2 Technical Support (`status = 'escalated'`).
- **Suspended Account (`account_status = 'suspended'`):** Check if caused by `subscriptions.status = 'past_due'`. If due to unpaid invoice, direct customer to update payment method. If `fraud_flagged`, escalate to Security without disclosing fraud flags.

### 3.1.1 Login issue — standard customer guidance ("How do I resolve a login issue?")
1. **Check the basics:** correct email address, Caps Lock off, no extra spaces.
2. **Wait if locked:** after 5 failed attempts the account locks for 15 minutes. Wait, then try again.
3. **Reset your password:** on the sign-in page choose **Forgot password**, then follow the link emailed to the account address (valid for 60 minutes).
4. **Check email delivery:** look in spam/junk; links are sent from the company's support domain. Allow up to 15 minutes.
5. **Try a clean session:** a private/incognito window, or clear cache and cookies.
6. **Still stuck?** Reply with the exact message shown (no passwords), approximate time, and browser/device so a specialist can look.

### 3.1.2 Additional access errors
| Symptom / code | Cause | Action |
|---|---|---|
| "Invalid credentials" repeatedly | Wrong password or wrong sign-in method (e.g., created with SSO) | Suggest reset or SSO sign-in; do not confirm whether an email exists on another account |
| Password reset email not arriving | Spam filter, typo, delay | Verify the address on the authenticated account, wait 15 min, resend once |
| 2FA code rejected | Device clock drift, expired code | Suggest syncing phone time, requesting a new code; backup codes under Security settings |
| Lost 2FA device | Cannot self-serve | Escalate to Security for identity verification; do not bypass |
| Account suspended, no `past_due` | Unknown cause | Escalate to Security without naming flags |
| Reported unauthorized login | Possible takeover | Immediate escalation (`POL-SEC-4.4` #2) |

### 3.1.3 Suspended accounts decision flow
1. Read `account_status`.
2. If `suspended`, read `subscriptions.status`.
3. `past_due` → tell the customer an invoice is unpaid; direct to **Settings → Billing → Update payment method**; payment retries follow `CAT-PRD-006` §7.4.
4. `fraud_flagged` → escalate to Security; message: "Your account requires manual review by our specialist team."
5. Other → escalate to L2.

---

## [RUN-TEC-3.2] Dashboard & Subscription Access Errors
- **Error `ERR_SUB_402` (Payment Required After Successful Charge):** Occurs when the frontend caches a stale `payment_pending` token after backend reconciliation. Once `[SOP-SYN-2.2]` syncs the subscription to `active`, instruct the customer to log out and log back in (or hard-refresh) to mint a fresh session token.
- **Error `ERR_API_503` (Upstream Gateway Timeout):** Transient service disruption. Retry read-only tool calls up to 2 times with exponential backoff. Never retry non-idempotent write operations without an idempotency key.

### 3.2.1 Customer-facing steps for `ERR_SUB_402`
1. Confirm (internally) that the subscription is `active` after `SOP-SYN-2.3` verification.
2. Ask the customer to sign out and sign back in.
3. If it persists, hard-refresh (Windows/Linux: Ctrl + Shift + R; Mac: Cmd + Shift + R) or try a private window.
4. If still failing after 15 minutes, escalate to L2 with browser/device details.

### 3.2.2 Other dashboard and feature errors
| Symptom / code | Likely cause | Action |
|---|---|---|
| Feature locked but plan includes it | Stale session or plan change not propagated | Verify plan in `subscriptions`; ask for re-login; escalate if persists |
| Feature missing after downgrade | Features exceed new plan limits | Explain plan limits (`CAT-PRD-006` §4–5) |
| "Limit reached" (storage/API/seats) | Plan limit exceeded | Show limit and upgrade path; do not raise limits |
| Invoice page blank | Invoice not generated yet or sync gap | Check invoice record; run `SOP-SYN-2.2` if payment succeeded |
| Seat invitations failing | Seat cap reached | Explain seat limit and prorated seat additions |
| Export fails or times out | Large dataset | Suggest smaller date ranges; escalate if repeated |
| `ERR_API_503` during refund verification | Gateway timeout | Retry read twice with backoff; if persistent → `POL-SEC-4.4` #3 |

---

## [RUN-TEC-3.3] Active Incident Handling
- Before troubleshooting widespread login or checkout failures, check active service status.
- During a confirmed P1 outage, classify the ticket as `outage`, link the incident reference, and do NOT invent resolution ETAs unless explicitly published in the incident notice.

### 3.3.1 Incident severity reference
| Severity | Definition | Examples | Customer messaging |
|---|---|---|---|
| P1 | Major outage affecting most customers or core functions (login, checkout, data access) | Platform down, payments failing globally | Acknowledge; link status page; share only published ETA |
| P2 | Significant degradation affecting a subset | Slow dashboards, delayed emails | Acknowledge; offer workaround if published |
| P3 | Minor issue with workaround | Single-feature bug | Standard troubleshooting |

### 3.3.2 Handling during an outage
1. Confirm incident on the status page / incident feed; record the incident reference.
2. Set ticket classification to `outage` (P1 only); attach the reference.
3. Do not run billing remediation that depends on affected services; hold reconciliation until the incident is marked recovered, unless the customer faces a financial duplicate (escalate to Billing Ops).
4. Message: acknowledge the problem, state published status, avoid guesses ("It should be fixed soon" is not allowed).
5. After recovery, re-check affected tickets in bulk; outage credits require the customer's request and Tier 2 approval (`POL-BIL-1.4`).

---

## [RUN-TEC-3.4] Payments & Checkout Troubleshooting
| Symptom | Cause | Action |
|---|---|---|
| Card declined at checkout | Bank decline, insufficient funds, expired card, AVS mismatch | Advise checking card details/billing address or contacting the bank; try another method |
| 3-D Secure fails or loops | Authentication not completed or blocked pop-up | Allow pop-ups; retry once; complete bank verification |
| Charged but subscription not active | Dropped webhook / retry storm | `SOP-SYN-2.2` |
| Bank shows two charges | Duplicate or pending hold | `SOP-SYN-2.2` and `POL-BIL-1.1` |
| Coupon not applied | Expired, ineligible, or wrong plan | Explain eligibility; never create or extend codes |
| Wrong tax amount | Billing country or tax ID not set | Advise updating billing details before the next invoice; corrections via credit note (`CAT-PRD-006` §8) |

## [RUN-TEC-3.5] Data Collection for Escalation to L2
Include: customer-visible error text and code, time and time zone, browser/OS/device, steps already tried, relevant (redacted) ticket and gateway references. Do not request passwords, full card numbers, or tokens; screenshots must be checked for sensitive data.

## [RUN-TEC-3.6] Escalation Matrix for Technical Issues
| Issue | Escalate to | Priority basis |
|---|---|---|
| `ERR_SSO_403` | L2 Technical Support | `POL-SEC-4.3` tier priority |
| Persistent `ERR_SUB_402` after re-login | L2 Technical Support | Tier priority |
| Reproducible bug affecting multiple customers | SRE on-call | Possible P2/P1 |
| Suspected takeover | Security Incident Response | Immediate |
| Persistent gateway 5xx | Billing Ops / L2 | `POL-SEC-4.4` #3 |

## [RUN-TEC-3.7] Revision History
| Version | Date | Change |
|---|---|---|
| 3.1 | 2026-11-20 | Previous release |
| 4.0 | 2026-12-08 | Added triage order, customer-facing login steps, additional access and dashboard errors, incident severity and handling, checkout troubleshooting, L2 data checklist, escalation matrix |
