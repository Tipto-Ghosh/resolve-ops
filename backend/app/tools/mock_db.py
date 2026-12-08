"""
mock_db.py
In-memory mock enterprise datastore using plain Python dictionaries.
Primary test persona: Sarah Jenkins (usr_8842) — Enterprise account with a
cross-domain incident spanning auth IPs, API keys, billing, and webhooks.
"""

from copy import deepcopy
from typing import Any

_INITIAL_STATE: dict[str, dict[str, Any]] = {
    "USERS": {
        "usr_8842": {
            "user_id": "usr_8842",
            "name": "Sarah Jenkins",
            "email": "s.jenkins@northstarlogistics.io",
            "role": "VP of Engineering",
            "org_id": "org_ent_409",
            "org_name": "Northstar Logistics Inc.",
            "tier": "Enterprise",
            "account_status": "active",  # active | frozen | suspended
            "mfa_enabled": True,
            "baseline_location": "San Francisco, US",
            "sla_response_minutes": 15,
            "created_at": "2024-03-12T09:00:00Z",
        },
        # Control user for non-incident / baseline tool testing
        "usr_1024": {
            "user_id": "usr_1024",
            "name": "Marcus Vance",
            "email": "mvance@cobaltlabs.dev",
            "role": "Lead Developer",
            "org_id": "org_pro_118",
            "org_name": "Cobalt Labs",
            "tier": "Pro",
            "account_status": "active",
            "mfa_enabled": True,
            "baseline_location": "Austin, US",
            "sla_response_minutes": 120,
            "created_at": "2025-01-20T14:30:00Z",
        },
    },
    "BILLING_HISTORY": {
        "usr_8842": {
            "currency": "USD",
            "monthly_base_plan": 2400.00,
            "auto_refund_limit": 250.00,  # Above this requires HITL approval
            "current_cycle_usage_usd": 850.00,
            "credit_balance_usd": 0.00,
            "transactions": [
                {
                    "tx_id": "inv_2026_10_8842",
                    "date": "2026-10-01T00:05:00Z",
                    "amount": 2400.00,
                    "type": "subscription",
                    "status": "paid",
                    "description": "Enterprise Monthly Platform Fee",
                    "flagged_anomaly": False,
                },
                {
                    "tx_id": "inv_2026_11_8842",
                    "date": "2026-11-01T00:05:00Z",
                    "amount": 2400.00,
                    "type": "subscription",
                    "status": "paid",
                    "description": "Enterprise Monthly Platform Fee",
                    "flagged_anomaly": False,
                },
                {
                    "tx_id": "inv_2026_12_8842",
                    "date": "2026-12-01T00:05:00Z",
                    "amount": 2400.00,
                    "type": "subscription",
                    "status": "paid",
                    "description": "Enterprise Monthly Platform Fee",
                    "flagged_anomaly": False,
                },
                {
                    "tx_id": "chg_2026_1206_overage",
                    "date": "2026-12-06T11:00:00Z",
                    "amount": 850.00,
                    "type": "usage_overage",
                    "status": "charged",
                    "description": "Metered API Overage (425,000 calls via key_live_77x9)",
                    "related_key_id": "key_live_77x9",
                    "disputed": True,
                    "flagged_anomaly": True,
                },
            ],
        },
        "usr_1024": {
            "currency": "USD",
            "monthly_base_plan": 199.00,
            "auto_refund_limit": 100.00,
            "current_cycle_usage_usd": 12.50,
            "credit_balance_usd": 0.00,
            "transactions": [
                {
                    "tx_id": "inv_2026_12_1024",
                    "date": "2026-12-01T00:05:00Z",
                    "amount": 199.00,
                    "type": "subscription",
                    "status": "paid",
                    "description": "Pro Monthly Platform Fee",
                    "flagged_anomaly": False,
                },
            ],
        },
    },
    "API_KEYS": {
        "usr_8842": [
            {
                "key_id": "key_live_91a2",
                "name": "Production Billing Sync",
                "prefix": "sk_live_91a2...",
                "status": "active",
                "scopes": ["read:billing", "write:webhooks"],
                "created_at": "2025-08-14T10:00:00Z",
                "created_by_ip": "73.162.44.19",
                "last_used_at": "2026-12-06T18:45:00Z",
                "requests_24h": 1180,
                "revoked_at": None,
                "revocation_reason": None,
            },
            {
                "key_id": "key_live_30f8",
                "name": "Legacy CI Runner",
                "prefix": "sk_live_30f8...",
                "status": "revoked",
                "scopes": ["read:deployments"],
                "created_at": "2025-02-01T09:15:00Z",
                "created_by_ip": "73.162.44.19",
                "last_used_at": "2026-10-19T17:50:00Z",
                "requests_24h": 0,
                "revoked_at": "2026-10-19T18:22:00Z",
                "revocation_reason": "routine_quarterly_rotation",
            },
            {
                "key_id": "key_live_77x9",
                "name": "temp-export-script",
                "prefix": "sk_live_77x9...",
                "status": "active",
                "scopes": ["admin:*", "read:billing", "write:inference"],
                "created_at": "2026-12-06T03:18:10Z",
                "created_by_ip": "185.220.101.47",
                "last_used_at": "2026-12-06T10:58:44Z",
                "requests_24h": 425000,
                "revoked_at": None,
                "revocation_reason": None,
            },
        ],
        "usr_1024": [
            {
                "key_id": "key_live_44c1",
                "name": "Staging App",
                "prefix": "sk_live_44c1...",
                "status": "active",
                "scopes": ["read:usage", "write:inference"],
                "created_at": "2026-04-10T12:00:00Z",
                "created_by_ip": "98.199.12.84",
                "last_used_at": "2026-12-06T17:10:00Z",
                "requests_24h": 340,
                "revoked_at": None,
                "revocation_reason": None,
            },
        ],
    },
    "AUTH_IPS": {
        "usr_8842": [
            {
                "event_id": "auth_5501",
                "timestamp": "2026-12-01T14:12:08Z",
                "ip": "73.162.44.19",
                "location": "San Francisco, US",
                "asn": "AS7922 Comcast Cable",
                "device": "MacBook Pro (Chrome 131)",
                "mfa_verified": True,
                "status": "success",
                "risk_flags": [],
            },
            {
                "event_id": "auth_5502",
                "timestamp": "2026-12-05T16:40:22Z",
                "ip": "73.162.44.19",
                "location": "San Francisco, US",
                "asn": "AS7922 Comcast Cable",
                "device": "MacBook Pro (Chrome 131)",
                "mfa_verified": True,
                "status": "success",
                "risk_flags": [],
            },
            {
                "event_id": "auth_5503",
                "timestamp": "2026-12-06T03:14:51Z",
                "ip": "185.220.101.47",
                "location": "Frankfurt, DE",
                "asn": "AS205100 Unknown Proxy / Exit Node",
                "device": "Linux Headless (Python-urllib)",
                "mfa_verified": False,
                "status": "success_session_replay",
                "risk_flags": [
                    "impossible_travel",
                    "tor_or_proxy_exit",
                    "mfa_bypassed_via_stolen_cookie",
                ],
            },
        ],
        "usr_1024": [
            {
                "event_id": "auth_6101",
                "timestamp": "2026-12-06T15:02:11Z",
                "ip": "98.199.12.84",
                "location": "Austin, US",
                "asn": "AS7018 AT&T Services",
                "device": "Windows 11 (Firefox 133)",
                "mfa_verified": True,
                "status": "success",
                "risk_flags": [],
            },
        ],
    },
    "WEBHOOK_LOGS": {
        "usr_8842": [
            {
                "log_id": "wh_901",
                "timestamp": "2026-12-01T00:05:03Z",
                "event_type": "invoice.paid",
                "endpoint": "https://api.northstarlogistics.io/webhooks/billing",
                "http_status": 200,
                "latency_ms": 142,
                "retries": 0,
                "error": None,
            },
            {
                "log_id": "wh_902",
                "timestamp": "2026-12-06T03:18:12Z",
                "event_type": "api_key.created",
                "endpoint": "https://api.northstarlogistics.io/webhooks/security",
                "http_status": 504,
                "latency_ms": 5001,
                "retries": 1,
                "error": "Gateway Timeout: security alert not delivered",
            },
            {
                "log_id": "wh_903",
                "timestamp": "2026-12-06T03:19:05Z",
                "event_type": "api_key.created",
                "endpoint": "https://api.northstarlogistics.io/webhooks/security",
                "http_status": 401,
                "latency_ms": 88,
                "retries": 3,
                "error": "Invalid HMAC signature — signing secret rotated/mismatched",
            },
            {
                "log_id": "wh_904",
                "timestamp": "2026-12-06T11:00:04Z",
                "event_type": "billing.overage_threshold_exceeded",
                "endpoint": "https://api.northstarlogistics.io/webhooks/billing",
                "http_status": 401,
                "latency_ms": 94,
                "retries": 3,
                "error": "Invalid HMAC signature — 3 retries exhausted",
            },
        ],
        "usr_1024": [
            {
                "log_id": "wh_950",
                "timestamp": "2026-12-01T00:05:04Z",
                "event_type": "invoice.paid",
                "endpoint": "https://hooks.cobaltlabs.dev/billing",
                "http_status": 200,
                "latency_ms": 118,
                "retries": 0,
                "error": None,
            },
        ],
    },
}

# Active mutable dictionaries imported by agent tools
USERS: dict[str, dict[str, Any]] = {}
BILLING_HISTORY: dict[str, dict[str, Any]] = {}
API_KEYS: dict[str, list[dict[str, Any]]] = {}
AUTH_IPS: dict[str, list[dict[str, Any]]] = {}
WEBHOOK_LOGS: dict[str, list[dict[str, Any]]] = {}


def reset_db() -> None:
    """Restore all in-memory tables to their clean initial state."""
    snapshot = deepcopy(_INITIAL_STATE)
    USERS.clear()
    USERS.update(snapshot["USERS"])

    BILLING_HISTORY.clear()
    BILLING_HISTORY.update(snapshot["BILLING_HISTORY"])

    API_KEYS.clear()
    API_KEYS.update(snapshot["API_KEYS"])

    AUTH_IPS.clear()
    AUTH_IPS.update(snapshot["AUTH_IPS"])

    WEBHOOK_LOGS.clear()
    WEBHOOK_LOGS.update(snapshot["WEBHOOK_LOGS"])


# Initialize immediately on module import
reset_db()