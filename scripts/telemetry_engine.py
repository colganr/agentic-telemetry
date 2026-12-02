#!/usr/bin/env python3
"""
Agentic Telemetry Engine (`telemetry_engine.py`)
================================================
Collects exact official server-side Antigravity / Cloud Code quota percentages & reset times
via `v1internal:retrieveUserQuotaSummary` (`Gemini Models` 5h & Weekly + `Claude & GPT` 5h & Weekly),
local transcript turn/token/media velocity, Context Multiplier Quota Arbitrage alerts,
and Google Cloud / AI Studio / GDP Credit Ledger balances (BigQuery + <60s Cloud Monitoring).
"""

import argparse
import base64
from datetime import datetime, timedelta, timezone
import fcntl
import glob
import hashlib
import json
import math
import os
import re
import secrets
import signal
import socket
import sqlite3
import ssl
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

LEDGER_PATH = os.path.expanduser(
    os.environ.get(
        "AGENTIC_CREDIT_LEDGER_PATH",
        "~/.gemini/config/agentic_widget_credit_ledger.json",
    )
)
WIDGET_CONFIG_PATH = os.path.expanduser("~/.gemini/config/agentic_widget_config.json")
WIDGET_CACHE_PATH = os.path.expanduser("~/.gemini/config/agentic_widget_telemetry.json")
BQ_CACHE_PATH = os.path.expanduser("~/.gemini/config/agentic_widget_bq_cache.json")
OAUTH_CACHE_PATH = os.path.expanduser("~/.gemini/config/agentic_widget_oauth_cache.json")
QUOTA_HISTORY_PATH = os.path.expanduser("~/.gemini/config/agentic_widget_quota_history.json")
GEMINI_CHAT_CACHE_PATH = os.path.expanduser("~/.gemini/config/agentic_widget_gemini_chat_cache.json")
GEMINI_WEB_PROFILE_DIR = os.path.expanduser("~/.gemini/config/gemini_web_profile")
GEMINI_WEB_LOCK_PATH = os.path.expanduser("~/.gemini/config/gemini_web_poll.lock")
GEMINI_WEB_LAST_DOM_PATH = os.path.expanduser("~/.gemini/config/gemini_web_last_dom.json")
GEMINI_WEB_USAGE_URL = "https://gemini.google.com/usage"
CHROME_MAC_BIN = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
AGY_QUOTA_CACHE_PATH = os.path.expanduser("~/.gemini/config/agentic_widget_agy_quota_cache.json")
TRANSCRIPT_CACHE_PATH = os.path.expanduser("~/.gemini/config/agentic_widget_transcript_cache.json")
CLAUDE_QUOTA_CACHE_PATH = os.path.expanduser("~/.gemini/config/agentic_widget_claude_quota_cache.json")
CLAUDE_QUOTA_HISTORY_PATH = os.path.expanduser("~/.gemini/config/agentic_widget_claude_quota_history.json")
CLAUDE_TRANSCRIPT_CACHE_PATH = os.path.expanduser("~/.gemini/config/agentic_widget_claude_transcript_cache.json")
VU_PEAK_CACHE_PATH = os.path.expanduser("~/.gemini/config/agentic_widget_vu_peak.json")
FIREBASE_SYNC_PATH = os.path.expanduser("~/.gemini/config/agentic_firebase_sync.json")
GOOGLE_SERVICES_JSON_PATH = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "android",
    "app",
    "google-services.json",
)
AGENT_DESKTOP_BIN = "/opt/homebrew/bin/agent-desktop"
CLAUDE_USAGE_URL = "https://api.anthropic.com/api/oauth/usage"

# Optional Antigravity / Cloud Code Desktop OAuth Client Credentials.
# Read from AGENTIC_AGY_CLIENT_ID / AGENTIC_AGY_CLIENT_SECRET env vars or
# ~/.gemini/config/agentic_widget_config.json (`agy_oauth_client_id` / `agy_oauth_client_secret`).
# Falls back cleanly to local weighted-token & transcript estimation when unset.
QUOTA_SUMMARY_URL = "https://daily-cloudcode-pa.googleapis.com/v1internal:retrieveUserQuotaSummary"


def _get_agy_oauth_client(cfg=None):
    cid = os.environ.get("AGENTIC_AGY_CLIENT_ID", "").strip()
    csec = os.environ.get("AGENTIC_AGY_CLIENT_SECRET", "").strip()
    if not cid or not csec:
        if cfg is None and os.path.exists(WIDGET_CONFIG_PATH):
            try:
                with open(WIDGET_CONFIG_PATH, "r", encoding="utf-8") as f:
                    cfg = json.load(f)
            except Exception:
                cfg = {}
        cfg = cfg or {}
        cid = cid or str(cfg.get("agy_oauth_client_id", "")).strip()
        csec = csec or str(cfg.get("agy_oauth_client_secret", "")).strip()
    return cid, csec

DEFAULT_CONFIG = {
    "subscription_tier": "Google AI Ultra 5x",
    "five_hour_turn_budget": 300,
    "weekly_turn_budget": 7500,
    "five_hour_web_prompt_budget": 250,
    "weekly_web_prompt_budget": 1750,
    "gemini_web_5h_manual_prompts": 0,
    "gemini_web_7d_manual_prompts": 0,
    "refresh_interval_seconds": 60,
    "cloud_sync_ttl_seconds": 300,
    "cloud_sync_enabled": True,
    "cloud_sync_push_interval_seconds": 45,
    "show_floating_hud_on_launch": True,
    "hud_layout_mode": "vertical",  # "horizontal" | "vertical" | "compact"
    "pace_visual_style": "dual_ring",  # "dual_ring" | "ghost_arc" | "runway_bar"
    "gauge_cluster_mode": "classic",  # "classic" | "chrono_zone" | "pace_vector" | "tank_countdown" | "daytona_coupled"
    "hud_show_antigravity": True,
    "hud_show_gemini_chat": False,
    "hud_show_claude": True,
    "vu_peak_decay_minutes": 60,  # 15 | 30 | 60 (1h default) | 120 (2h) | 0 (Hold until reset)
}


def load_widget_config():
    os.makedirs(os.path.dirname(WIDGET_CONFIG_PATH), exist_ok=True)
    cfg = DEFAULT_CONFIG.copy()
    if os.path.exists(WIDGET_CONFIG_PATH):
        try:
            with open(WIDGET_CONFIG_PATH, "r", encoding="utf-8") as f:
                user_cfg = json.load(f)
                cfg.update(user_cfg)
                # Migrate legacy boolean `hud_compact_mode` if present
                if "hud_layout_mode" not in user_cfg and user_cfg.get("hud_compact_mode"):
                    cfg["hud_layout_mode"] = "compact"
        except Exception:
            pass
    else:
        save_widget_config(cfg)
    return cfg


def save_widget_config(cfg):
    os.makedirs(os.path.dirname(WIDGET_CONFIG_PATH), exist_ok=True)
    with open(WIDGET_CONFIG_PATH, "w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2)


def _get_antigravity_refresh_token():
    """Returns the Antigravity OAuth refresh_token (legacy JSON or macOS Keychain go-keyring-base64)."""
    token_candidates = [
        os.path.expanduser("~/.gemini/jetski-standalone-oauth-token"),
        os.path.expanduser("~/.gemini/antigravity/antigravity-oauth-token"),
        os.path.expanduser("~/.gemini/antigravity-cli/antigravity-oauth-token"),
    ]
    for p in token_candidates:
        if os.path.exists(p):
            try:
                with open(p, "r", encoding="utf-8") as f:
                    d = json.load(f)
                rt = (d.get("token") or {}).get("refresh_token") or d.get("refresh_token")
                if rt:
                    return rt
            except Exception:
                continue

    # Antigravity 2.x migrated OAuth credentials into macOS Keychain (service="gemini", account="antigravity")
    try:
        r = subprocess.run(
            ["/usr/bin/security", "find-generic-password", "-s", "gemini", "-a", "antigravity", "-w"],
            capture_output=True,
            text=True,
            timeout=5,
        )
        if r.returncode == 0 and r.stdout:
            raw = r.stdout.strip()
            if raw.startswith("go-keyring-base64:"):
                raw = base64.b64decode(raw.split(":", 1)[1]).decode("utf-8", errors="ignore")
            elif not raw.startswith("{"):
                try:
                    dec = base64.b64decode(raw).decode("utf-8", errors="ignore")
                    if dec.strip().startswith("{"):
                        raw = dec
                except Exception:
                    pass
            d = json.loads(raw)
            rt = (d.get("token") or {}).get("refresh_token") or d.get("refresh_token")
            if rt:
                return rt
    except Exception:
        pass
    return None


def _get_fresh_antigravity_access_token():
    """Refreshes and caches (`50m`) the Antigravity OAuth token without mutating Antigravity's own files."""
    now_ts = datetime.now(timezone.utc).timestamp()
    if os.path.exists(OAUTH_CACHE_PATH):
        try:
            with open(OAUTH_CACHE_PATH, "r", encoding="utf-8") as f:
                c = json.load(f)
            if c.get("access_token") and now_ts < float(c.get("expires_at_ts", 0)) - 120:
                return c["access_token"]
        except Exception:
            pass

    client_id, client_secret = _get_agy_oauth_client()
    if not client_id or not client_secret:
        return None

    refresh_token = _get_antigravity_refresh_token()
    if not refresh_token:
        return None

    data = urllib.parse.urlencode(
        {
            "client_id": client_id,
            "client_secret": client_secret,
            "refresh_token": refresh_token,
            "grant_type": "refresh_token",
        }
    ).encode("utf-8")

    req = urllib.request.Request("https://oauth2.googleapis.com/token", data=data, method="POST")
    with urllib.request.urlopen(req, timeout=8) as resp:
        res = json.loads(resp.read().decode("utf-8"))

    access_token = res.get("access_token")
    expires_in = int(res.get("expires_in", 3599))
    if access_token:
        try:
            os.makedirs(os.path.dirname(OAUTH_CACHE_PATH), exist_ok=True)
            with open(OAUTH_CACHE_PATH, "w", encoding="utf-8") as f:
                json.dump(
                    {
                        "access_token": access_token,
                        "expires_at_ts": now_ts + expires_in,
                    },
                    f,
                )
            os.chmod(OAUTH_CACHE_PATH, 0o600)
        except Exception:
            pass
    return access_token


def _load_firebase_client_config():
    """Reads Firebase project_id and Web/Android API key from android/app/google-services.json."""
    if os.path.exists(GOOGLE_SERVICES_JSON_PATH):
        try:
            with open(GOOGLE_SERVICES_JSON_PATH, "r", encoding="utf-8") as f:
                gs = json.load(f)
            project_id = (gs.get("project_info") or {}).get("project_id")
            api_key = (((gs.get("client") or [{}])[0].get("api_key") or [{}])[0]).get("current_key")
            if project_id and api_key:
                return project_id, api_key
        except Exception:
            pass
    return None, None


def _load_firebase_sync_state():
    if os.path.exists(FIREBASE_SYNC_PATH):
        try:
            with open(FIREBASE_SYNC_PATH, "r", encoding="utf-8") as f:
                return json.load(f)
        except Exception:
            pass
    return {}


def _save_firebase_sync_state(state):
    os.makedirs(os.path.dirname(FIREBASE_SYNC_PATH), exist_ok=True)
    with open(FIREBASE_SYNC_PATH, "w", encoding="utf-8") as f:
        json.dump(state, f, indent=2)
    try:
        os.chmod(FIREBASE_SYNC_PATH, 0o600)
    except Exception:
        pass


def _firebase_post_json(url, payload, timeout=5.0):
    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=data,
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def _ensure_firebase_sync_account(create_if_missing=False, rotate=False):
    """Signs up or refreshes the per-user Firebase Email/Password sync identity (0600 local cache)."""
    state = {} if rotate else _load_firebase_sync_state()
    project_id, api_key = _load_firebase_client_config()
    if not project_id or not api_key:
        project_id = state.get("project_id")
        api_key = state.get("api_key")
    if not project_id or not api_key:
        return None

    now_ts = time.time()
    if not state.get("email") or not state.get("password"):
        if not create_if_missing:
            return None
        email = f"sync-{secrets.token_hex(6)}@agentictelemetry.app"
        password = secrets.token_urlsafe(24)
        res = _firebase_post_json(
            f"https://identitytoolkit.googleapis.com/v1/accounts:signUp?key={urllib.parse.quote(api_key)}",
            {"email": email, "password": password, "returnSecureToken": True},
        )
        state = {
            "project_id": project_id,
            "api_key": api_key,
            "email": email,
            "password": password,
            "uid": res.get("localId"),
            "id_token": res.get("idToken"),
            "refresh_token": res.get("refreshToken"),
            "expires_at_ts": now_ts + int(res.get("expiresIn", 3600)),
            "last_push_ts": 0,
            "last_push_hash": "",
        }
        _save_firebase_sync_state(state)
        return state

    state["project_id"] = project_id
    state["api_key"] = api_key

    # Refresh ID token if expired or missing
    if not state.get("id_token") or now_ts >= float(state.get("expires_at_ts", 0)) - 120:
        refreshed = False
        if state.get("refresh_token"):
            try:
                form = urllib.parse.urlencode(
                    {"grant_type": "refresh_token", "refresh_token": state["refresh_token"]}
                ).encode("utf-8")
                req = urllib.request.Request(
                    f"https://securetoken.googleapis.com/v1/token?key={urllib.parse.quote(api_key)}",
                    data=form,
                    headers={"Content-Type": "application/x-www-form-urlencoded"},
                    method="POST",
                )
                with urllib.request.urlopen(req, timeout=5.0) as resp:
                    res = json.loads(resp.read().decode("utf-8"))
                if res.get("id_token"):
                    state["id_token"] = res["id_token"]
                    state["refresh_token"] = res.get("refresh_token", state["refresh_token"])
                    state["uid"] = res.get("user_id", state.get("uid"))
                    state["expires_at_ts"] = now_ts + int(res.get("expires_in", 3600))
                    refreshed = True
            except Exception:
                refreshed = False

        if not refreshed:
            res = _firebase_post_json(
                f"https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key={urllib.parse.quote(api_key)}",
                {
                    "email": state["email"],
                    "password": state["password"],
                    "returnSecureToken": True,
                },
            )
            state["uid"] = res.get("localId", state.get("uid"))
            state["id_token"] = res.get("idToken")
            state["refresh_token"] = res.get("refreshToken", state.get("refresh_token"))
            state["expires_at_ts"] = now_ts + int(res.get("expiresIn", 3600))

        _save_firebase_sync_state(state)

    return state


def _push_payload_to_firestore(payload, force_push=False):
    """Pushes compact telemetry snapshot to Firestore `telemetry_users/{uid}/snapshots/latest`."""
    try:
        cfg = payload.get("config") or load_widget_config()
        if not cfg.get("cloud_sync_enabled", True) and not force_push:
            return False

        state = _ensure_firebase_sync_account(create_if_missing=False)
        if not state or not state.get("uid") or not state.get("id_token"):
            return False

        now_ts = time.time()
        min_interval = int(cfg.get("cloud_sync_push_interval_seconds", 45))

        compact = json.loads(json.dumps(payload))
        hash_copy = json.loads(json.dumps(compact))
        hash_copy.pop("generated_at_utc", None)
        payload_hash = hashlib.sha256(
            json.dumps(hash_copy, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()

        elapsed = now_ts - float(state.get("last_push_ts", 0))
        if not force_push:
            if payload_hash == state.get("last_push_hash") and elapsed < 180:
                return False
            if elapsed < min_interval:
                return False

        raw_json = json.dumps(compact, separators=(",", ":"))
        if len(raw_json.encode("utf-8")) > 190000:
            ledger = compact.get("cloud_ledger") or {}
            if isinstance(ledger.get("live_monitoring_calls"), list):
                ledger["live_monitoring_calls"] = ledger["live_monitoring_calls"][:8]
            raw_json = json.dumps(compact, separators=(",", ":"))[:195000]

        host = (socket.gethostname() or "Mac")[:128]
        doc_url = (
            f"https://firestore.googleapis.com/v1/projects/{urllib.parse.quote(state['project_id'])}"
            f"/databases/(default)/documents/telemetry_users/{urllib.parse.quote(state['uid'])}/snapshots/latest"
        )
        doc_body = {
            "fields": {
                "telemetry_json": {"stringValue": raw_json},
                "updated_epoch": {"integerValue": str(int(now_ts))},
                "schema_version": {"integerValue": "1"},
                "source_host": {"stringValue": host},
            }
        }
        req = urllib.request.Request(
            doc_url,
            data=json.dumps(doc_body).encode("utf-8"),
            headers={
                "Content-Type": "application/json",
                "Authorization": f"Bearer {state['id_token']}",
            },
            method="PATCH",
        )
        with urllib.request.urlopen(req, timeout=5.0) as resp:
            _ = resp.read()

        state["last_push_ts"] = int(now_ts)
        state["last_push_hash"] = payload_hash
        _save_firebase_sync_state(state)
        return True
    except urllib.error.HTTPError as e:
        if e.code == 401:
            try:
                st = _load_firebase_sync_state()
                if st:
                    st["expires_at_ts"] = 0
                    _save_firebase_sync_state(st)
            except Exception:
                pass
        return False
    except Exception:
        return False


def generate_android_pairing_payload(include_agy_token=True, rotate=False):
    """Creates/refreshes sync account, pushes fresh telemetry, and builds an agentictelemetry://pair URI."""
    state = _ensure_firebase_sync_account(create_if_missing=True, rotate=rotate)
    if not state or not state.get("uid"):
        return {"status": "error", "error": "Unable to initialize Firebase sync account"}

    payload = build_full_telemetry(force_cloud=False, force_chat=False)
    pushed = _push_payload_to_firestore(payload, force_push=True)

    pair_obj = {
        "v": 1,
        "p": state["project_id"],
        "e": state["email"],
        "pw": state["password"],
        "u": state["uid"],
        "h": (socket.gethostname() or "Mac")[:64],
    }
    rt = _get_antigravity_refresh_token() if include_agy_token else None
    if rt:
        pair_obj["rt"] = rt

    raw_b64 = base64.urlsafe_b64encode(
        json.dumps(pair_obj, separators=(",", ":")).encode("utf-8")
    ).decode("ascii").rstrip("=")
    pairing_uri = f"agentictelemetry://pair?d={raw_b64}"

    return {
        "status": "ok",
        "pairing_uri": pairing_uri,
        "uid": state["uid"],
        "email": state["email"],
        "project_id": state["project_id"],
        "host": pair_obj["h"],
        "has_offline_agy_token": bool(rt),
        "firestore_pushed": bool(pushed),
    }


def _is_on_battery_power():
    """Fast <5ms check of macOS power source ('Battery Power' vs 'AC Power')."""
    try:
        r = subprocess.run(["/usr/bin/pmset", "-g", "batt"], capture_output=True, text=True, timeout=1.0)
        return "Battery Power" in (r.stdout or "")
    except Exception:
        return False


def _get_latest_transcript_mtime():
    """Sub-millisecond (<0.4ms) local filesystem mtime check across Antigravity transcripts."""
    pattern = os.path.expanduser("~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl")
    latest = 0.0
    for p in glob.glob(pattern):
        try:
            mt = os.path.getmtime(p)
            if mt > latest:
                latest = mt
        except Exception:
            pass
    return round(latest, 3)


def _recompute_quota_reset_seconds(buckets_dict, now):
    for b in buckets_dict.values():
        rt_str = b.get("reset_time_iso", "")
        if rt_str:
            try:
                rt_dt = datetime.fromisoformat(rt_str.replace("Z", "+00:00"))
                b["reset_seconds"] = max(0, int((rt_dt - now).total_seconds()))
            except Exception:
                pass
    return buckets_dict


def poll_official_antigravity_quotas(force=False, on_battery=False, latest_transcript_mtime=0.0):
    """
    Calls `POST https://daily-cloudcode-pa.googleapis.com/v1internal:retrieveUserQuotaSummary`
    (`User-Agent: antigravity/hub/2.30.0`) to retrieve the EXACT 1:1 `remainingFraction` and
    `resetTime` shown inside Antigravity's native "View Usage" popover for both:
      - `Gemini Models` (`gemini-5h`, `gemini-weekly`)
      - `Claude and GPT models` (`3p-5h`, `3p-weekly`)

    Smart Event-Driven Gate:
      - If no local Antigravity transcript has been modified since the last poll (`latest_transcript_mtime <= cached_mtime`),
        reuses the cached server quota for up to `180s` on AC power (`600s` on Battery power) with 0 network calls!
      - The instant a new turn is written to `transcript.jsonl`, it polls Google's quota endpoint immediately.
    """
    now = datetime.now(timezone.utc)
    now_ts = now.timestamp()
    idle_ttl = 600.0 if on_battery else 180.0

    if not force and os.path.exists(AGY_QUOTA_CACHE_PATH):
        try:
            with open(AGY_QUOTA_CACHE_PATH, "r", encoding="utf-8") as f:
                c = json.load(f)
            c_ts = float(c.get("polled_at_ts", 0.0))
            c_mt = float(c.get("transcript_mtime", 0.0))
            c_buckets = c.get("buckets")
            if c_buckets and latest_transcript_mtime <= c_mt and (now_ts - c_ts) < idle_ttl:
                return _recompute_quota_reset_seconds(c_buckets, now)
        except Exception:
            pass

    try:
        access_token = _get_fresh_antigravity_access_token()
        if not access_token:
            return None

        req = urllib.request.Request(
            QUOTA_SUMMARY_URL,
            data=b"{}",
            headers={
                "Authorization": f"Bearer {access_token}",
                "Content-Type": "application/json",
                "User-Agent": "antigravity/hub/2.30.0",
            },
            method="POST",
        )
        with urllib.request.urlopen(req, timeout=8) as resp:
            raw = json.loads(resp.read().decode("utf-8"))

        parsed = {}
        for grp in raw.get("groups", []):
            for b in grp.get("buckets", []):
                bid = b.get("bucketId", "")
                rem_frac = float(b.get("remainingFraction", 1.0))
                rem_pct = round(rem_frac * 100.0, 1)
                used_pct = round(max(0.0, 100.0 - rem_pct), 1)
                rt_str = b.get("resetTime", "")
                reset_secs = 0
                if rt_str:
                    try:
                        rt_dt = datetime.fromisoformat(rt_str.replace("Z", "+00:00"))
                        reset_secs = max(0, int((rt_dt - now).total_seconds()))
                    except Exception:
                        reset_secs = 0
                parsed[bid] = {
                    "bucket_id": bid,
                    "window": b.get("window", ""),
                    "remaining_fraction": rem_frac,
                    "remaining_pct": rem_pct,
                    "used_pct": used_pct,
                    "reset_time_iso": rt_str,
                    "reset_seconds": reset_secs,
                    "description": b.get("description", ""),
                }
        try:
            with open(AGY_QUOTA_CACHE_PATH, "w", encoding="utf-8") as f:
                json.dump(
                    {
                        "polled_at_ts": now_ts,
                        "transcript_mtime": latest_transcript_mtime,
                        "buckets": parsed,
                    },
                    f,
                )
        except Exception:
            pass
        return parsed
    except Exception:
        # On transient network/auth error, fall back to recent cached official buckets (<60m)
        # instead of collapsing to inaccurate local turn-count estimates.
        if os.path.exists(AGY_QUOTA_CACHE_PATH):
            try:
                with open(AGY_QUOTA_CACHE_PATH, "r", encoding="utf-8") as f:
                    c = json.load(f)
                if c.get("buckets") and (now_ts - float(c.get("polled_at_ts", 0.0))) < 3600.0:
                    return _recompute_quota_reset_seconds(c["buckets"], now)
            except Exception:
                pass
        return None


def _parse_gemini_chat_reset_str(reset_str, now_local):
    """
    Parses `gemini.google.com/usage` and `Gemini.app` Usage limits reset labels such as:
      - 'Resets at 8:19 AM' / 'Resets at 3:19PM'
      - 'Resets Nov 17 at 1:19 PM' / 'Resets Nov 17, 1:19 PM'
      - 'Resets Tuesday at 1:19 PM' / 'Resets Tue at 1:19 PM'
      - 'Resets in 3 hours, 35 minutes' / 'will fully refresh in 2 days, 18 hours'
    Returns `(reset_seconds, reset_iso)`.
    """
    s = re.sub(r"[\u202f\xa0\s]+", " ", str(reset_str or "")).strip()
    if not s or s.lower() in ("awaiting web sync", "ready · 0% used", "resets in 5h", "resets in 7d"):
        return 0, ""

    # Case 1: "Resets Nov 17 at 1:19 PM" or "Resets Nov 17, 1:19 PM"
    m_date = re.search(r"Resets?\s+([A-Za-z]{3})[a-z]*\s+(\d{1,2})(?:\s+at|,)?\s+(\d{1,2}:\d{2}\s*[APap][Mm])", s, re.IGNORECASE)
    if m_date:
        mon_s, day_s, time_s = m_date.group(1).title(), m_date.group(2), m_date.group(3).upper().replace(" ", "")
        try:
            dt_naive = datetime.strptime(f"{now_local.year} {mon_s} {int(day_s)} {time_s}", "%Y %b %d %I:%M%p")
            dt_loc = dt_naive.replace(tzinfo=now_local.tzinfo)
            if (dt_loc - now_local).total_seconds() < -86400 * 30:
                dt_loc = dt_loc.replace(year=now_local.year + 1)
            secs = max(0, int((dt_loc - now_local).total_seconds()))
            return secs, dt_loc.isoformat()
        except Exception:
            pass

    # Case 2: "Resets Tuesday at 1:19 PM" / "Resets Tue, 1:19 PM"
    m_wk = re.search(
        r"Resets?\s+(Mon(?:day)?|Tue(?:sday)?|Wed(?:nesday)?|Thu(?:rsday)?|Fri(?:day)?|Sat(?:urday)?|Sun(?:day)?)(?:\s+at|,)?\s+(\d{1,2}:\d{2}\s*[APap][Mm])",
        s,
        re.IGNORECASE,
    )
    if m_wk:
        wk_map = {"mon": 0, "tue": 1, "wed": 2, "thu": 3, "fri": 4, "sat": 5, "sun": 6}
        target_wd = wk_map.get(m_wk.group(1)[:3].lower(), -1)
        time_s = m_wk.group(2).upper().replace(" ", "")
        if target_wd >= 0:
            try:
                t_parsed = datetime.strptime(time_s, "%I:%M%p").time()
                days_ahead = (target_wd - now_local.weekday()) % 7
                dt_loc = (now_local + timedelta(days=days_ahead)).replace(
                    hour=t_parsed.hour, minute=t_parsed.minute, second=0, microsecond=0
                )
                if (dt_loc - now_local).total_seconds() < -180:
                    dt_loc = dt_loc + timedelta(days=7)
                secs = max(0, int((dt_loc - now_local).total_seconds()))
                return secs, dt_loc.isoformat()
            except Exception:
                pass

    # Case 3: "Resets at 8:19 AM" / "Resets 3:19PM"
    m_time = re.search(r"Resets?(?:\s+at)?\s+(\d{1,2}:\d{2}\s*[APap][Mm])", s, re.IGNORECASE)
    if m_time:
        time_s = m_time.group(1).upper().replace(" ", "")
        try:
            t_parsed = datetime.strptime(time_s, "%I:%M%p").time()
            dt_loc = now_local.replace(
                hour=t_parsed.hour, minute=t_parsed.minute, second=0, microsecond=0
            )
            if (dt_loc - now_local).total_seconds() < -180:
                dt_loc = dt_loc + timedelta(days=1)
            secs = max(0, int((dt_loc - now_local).total_seconds()))
            return secs, dt_loc.isoformat()
        except Exception:
            pass

    # Case 4: Relative duration ("Resets in 3 hours, 35 minutes" / "refresh in 2 days, 18 hours" / "Resets in 4h 12m")
    if re.search(r"\bin\s+\d", s, re.IGNORECASE):
        m_d = re.search(r"(\d+)\s*d(?:ay)?s?\b", s, re.IGNORECASE)
        m_h = re.search(r"(\d+)\s*h(?:our|r)?s?\b", s, re.IGNORECASE)
        m_m = re.search(r"(\d+)\s*m(?:in(?:ute)?)?s?\b", s, re.IGNORECASE)
        if m_d or m_h or m_m:
            secs = (
                (int(m_d.group(1)) * 86400 if m_d else 0)
                + (int(m_h.group(1)) * 3600 if m_h else 0)
                + (int(m_m.group(1)) * 60 if m_m else 0)
            )
            if secs > 0:
                dt_loc = now_local + timedelta(seconds=secs)
                return secs, dt_loc.isoformat()

    return 0, ""


def _get_gemini_signin_chrome_pids():
    """Returns main Chrome PIDs running against isolated `GEMINI_WEB_PROFILE_DIR` (never touches main Chrome)."""
    pids = []
    try:
        ps = subprocess.run(["/bin/ps", "-ax", "-o", "pid=,command="], capture_output=True, text=True, timeout=1.5)
        for line in (ps.stdout or "").splitlines():
            line = line.strip()
            if not line or GEMINI_WEB_PROFILE_DIR not in line:
                continue
            if "Google Chrome" not in line:
                continue
            if "--type=" in line or "--headless" in line:
                continue
            parts = line.split(None, 1)
            if parts and parts[0].isdigit():
                pids.append(int(parts[0]))
    except Exception:
        pass
    return pids


def _close_gemini_signin_chrome():
    """Cleanly terminates ONLY the isolated `GEMINI_WEB_PROFILE_DIR` Sign-In Chrome so SQLite flushes cookies."""
    pids = _get_gemini_signin_chrome_pids()
    if not pids:
        return
    for pid in pids:
        try:
            os.kill(pid, signal.SIGTERM)
        except Exception:
            pass
    deadline = time.time() + 2.8
    while time.time() < deadline:
        if not _get_gemini_signin_chrome_pids():
            break
        time.sleep(0.12)
    for lk in ("SingletonLock", "SingletonCookie", "SingletonSocket"):
        lp = os.path.join(GEMINI_WEB_PROFILE_DIR, lk)
        if os.path.lexists(lp) and not _get_gemini_signin_chrome_pids():
            try:
                os.unlink(lp)
            except Exception:
                pass


def _get_gemini_web_cookies_mtime():
    """Fast `<0.3ms` mtime check on isolated `gemini_web_profile` Cookies DB."""
    latest = 0.0
    for rel in ("Default/Cookies", "Default/Cookies-wal", "Default/Cookies-journal", "Cookies"):
        p = os.path.join(GEMINI_WEB_PROFILE_DIR, rel)
        if os.path.exists(p):
            try:
                mt = os.path.getmtime(p)
                if mt > latest:
                    latest = mt
            except Exception:
                pass
    return round(latest, 3)


def open_gemini_web_login_window():
    """
    Launches a genuine, non-automated Google Chrome window (`--use-mock-keychain --password-store=basic`)
    pointed at `https://gemini.google.com/usage` inside `~/.gemini/config/gemini_web_profile`.
    """
    os.makedirs(GEMINI_WEB_PROFILE_DIR, mode=0o700, exist_ok=True)
    existing = _get_gemini_signin_chrome_pids()
    if existing:
        subprocess.Popen(
            [
                CHROME_MAC_BIN,
                f"--user-data-dir={GEMINI_WEB_PROFILE_DIR}",
                "--use-mock-keychain",
                "--password-store=basic",
                "--no-first-run",
                "--no-default-browser-check",
                GEMINI_WEB_USAGE_URL,
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
    else:
        for lk in ("SingletonLock", "SingletonCookie", "SingletonSocket"):
            lp = os.path.join(GEMINI_WEB_PROFILE_DIR, lk)
            if os.path.lexists(lp):
                try:
                    os.unlink(lp)
                except Exception:
                    pass
        subprocess.Popen(
            [
                CHROME_MAC_BIN,
                f"--user-data-dir={GEMINI_WEB_PROFILE_DIR}",
                "--use-mock-keychain",
                "--password-store=basic",
                "--no-first-run",
                "--no-default-browser-check",
                "--new-window",
                GEMINI_WEB_USAGE_URL,
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
    time.sleep(0.45)


def _parse_gemini_usage_dom(lines, progressbars=None):
    """
    Parses rendered lines and ARIA progressbars from `https://gemini.google.com/usage`
    (handles both `% used` and `% remaining` formats, plus absolute or relative reset labels).
    """
    updated_label = "Updated just now"
    cur_used_pct = None
    cur_reset_label = ""
    wk_used_pct = None
    wk_reset_label = ""

    section = None
    section_is_remaining = False

    for raw_ln in lines:
        t = re.sub(r"[\u202f\xa0\s]+", " ", str(raw_ln or "")).strip()
        if not t:
            continue
        tl = t.lower()

        if tl.startswith("updated "):
            updated_label = t
            continue

        if re.search(r"\b(current usage|5-hour|five hour|5 hour|session limit|session usage)\b", tl) and not tl.startswith("you have"):
            section = "current"
            section_is_remaining = ("remaining" in tl or "left" in tl)
            m_inline_used = re.search(r"(\d+(?:\.\d+)?)\s*%\s*used", t, re.IGNORECASE)
            m_inline_rem = re.search(r"(\d+(?:\.\d+)?)\s*%\s*(?:remaining|left)", t, re.IGNORECASE)
            if m_inline_used:
                cur_used_pct = float(m_inline_used.group(1))
            elif m_inline_rem:
                cur_used_pct = round(max(0.0, 100.0 - float(m_inline_rem.group(1))), 1)
            continue

        if re.search(r"\b(weekly limit|weekly usage|7-day|seven day)\b", tl) and not tl.startswith("you have"):
            section = "weekly"
            section_is_remaining = ("remaining" in tl or "left" in tl)
            m_inline_used = re.search(r"(\d+(?:\.\d+)?)\s*%\s*used", t, re.IGNORECASE)
            m_inline_rem = re.search(r"(\d+(?:\.\d+)?)\s*%\s*(?:remaining|left)", t, re.IGNORECASE)
            if m_inline_used:
                wk_used_pct = float(m_inline_used.group(1))
            elif m_inline_rem:
                wk_used_pct = round(max(0.0, 100.0 - float(m_inline_rem.group(1))), 1)
            continue

        if re.match(r"^(advanced settings|auto model selection|extensions|privacy)\b", tl):
            section = None
            continue

        if section in ("current", "weekly"):
            val_used = None
            m_u = re.search(r"(\d+(?:\.\d+)?)\s*%\s*used\b", t, re.IGNORECASE)
            m_r = re.search(r"(\d+(?:\.\d+)?)\s*%\s*(?:remaining|left)\b", t, re.IGNORECASE)
            m_bare = re.match(r"^(\d+(?:\.\d+)?)\s*%$", t)
            if m_u:
                val_used = float(m_u.group(1))
            elif m_r:
                val_used = round(max(0.0, 100.0 - float(m_r.group(1))), 1)
            elif m_bare:
                raw_v = float(m_bare.group(1))
                val_used = round(max(0.0, 100.0 - raw_v), 1) if section_is_remaining else raw_v

            if val_used is not None:
                if section == "current" and cur_used_pct is None:
                    cur_used_pct = val_used
                elif section == "weekly" and wk_used_pct is None:
                    wk_used_pct = val_used

            m_rst = re.search(r"(Resets?\b[^.\n]*)", t, re.IGNORECASE)
            if not m_rst:
                m_ref = re.search(r"((?:fully\s+)?refresh(?:es)?\s+in\s+[^.\n]+)", t, re.IGNORECASE)
                if m_ref:
                    rst_txt = re.sub(r"^(?:fully\s+)?refresh(?:es)?\s+", "Resets ", m_ref.group(1).strip(), flags=re.IGNORECASE)
                else:
                    rst_txt = ""
            else:
                rst_txt = m_rst.group(1).strip()

            if rst_txt:
                if section == "current" and not cur_reset_label:
                    cur_reset_label = rst_txt
                elif section == "weekly" and not wk_reset_label:
                    wk_reset_label = rst_txt

    if progressbars and (cur_used_pct is None or wk_used_pct is None):
        vals = []
        for pb in progressbars:
            try:
                vn = float(pb.get("now"))
                vm = float(pb.get("max") or 100.0)
                if vm > 0:
                    vals.append(round(min(100.0, max(0.0, (vn / vm) * 100.0)), 1))
            except Exception:
                pass
        if cur_used_pct is None and len(vals) >= 1:
            cur_used_pct = vals[0]
        if wk_used_pct is None and len(vals) >= 2:
            wk_used_pct = vals[1]

    if cur_used_pct is None and wk_used_pct is None:
        return None

    c_pct = round(min(100.0, max(0.0, cur_used_pct if cur_used_pct is not None else 0.0)), 1)
    w_pct = round(min(100.0, max(0.0, wk_used_pct if wk_used_pct is not None else 0.0)), 1)
    if not cur_reset_label:
        cur_reset_label = "Ready · 0% used" if c_pct <= 0.0 else "Resets in 5h"
    if not wk_reset_label:
        wk_reset_label = "Ready · 0% used" if w_pct <= 0.0 else "Resets in 7d"

    return {
        "updated_label": updated_label,
        "five_hour_used_pct": c_pct,
        "five_hour_reset_label": cur_reset_label,
        "weekly_used_pct": w_pct,
        "weekly_reset_label": wk_reset_label,
    }


def _poll_gemini_web_headless(force_close_signin=False, blocking_lock=False):
    """
    100% invisible headless Playwright (`channel="chrome"`, `headless=True`) poller for
    `https://gemini.google.com/usage` using `~/.gemini/config/gemini_web_profile`.
    """
    signin_pids = _get_gemini_signin_chrome_pids()
    if signin_pids:
        if not force_close_signin:
            return {"status": "signing_in", "signin_pid": signin_pids[0]}
        _close_gemini_signin_chrome()

    if not os.path.exists(GEMINI_WEB_PROFILE_DIR) or _get_gemini_web_cookies_mtime() <= 0.0:
        return {"status": "auth_required", "reason": "No Gemini Web session yet"}

    os.makedirs(os.path.dirname(GEMINI_WEB_LOCK_PATH), exist_ok=True)
    lock_fd = open(GEMINI_WEB_LOCK_PATH, "w")
    try:
        try:
            lock_flags = fcntl.LOCK_EX if blocking_lock else (fcntl.LOCK_EX | fcntl.LOCK_NB)
            fcntl.flock(lock_fd, lock_flags)
        except BlockingIOError:
            return {"status": "busy"}

        signin_pids2 = _get_gemini_signin_chrome_pids()
        if signin_pids2:
            if not force_close_signin:
                return {"status": "signing_in", "signin_pid": signin_pids2[0]}
            _close_gemini_signin_chrome()

        from playwright.sync_api import sync_playwright  # type: ignore

        with sync_playwright() as p:
            ctx = p.chromium.launch_persistent_context(
                GEMINI_WEB_PROFILE_DIR,
                channel="chrome",
                headless=True,
                args=["--no-first-run", "--no-default-browser-check"],
            )
            try:
                page = ctx.pages[0] if ctx.pages else ctx.new_page()
                page.goto(GEMINI_WEB_USAGE_URL, wait_until="domcontentloaded", timeout=18000)

                parsed = None
                final_url = page.url
                body_lines = []
                progressbars = []
                start_wait = time.time()

                while (time.time() - start_wait) < 11.0:
                    final_url = page.url
                    u_low = final_url.lower()
                    if "accounts.google.com" in u_low or "servicelogin" in u_low:
                        return {"status": "auth_required", "reason": "Google Sign-In required"}

                    if (time.time() - start_wait) >= 1.5 and "/usage" not in u_low and u_low.rstrip("/").endswith("/app"):
                        return {"status": "auth_required", "reason": "Redirected to /app (sign in required)"}

                    snap = page.evaluate(
                        """() => {
                            const txt = document.body ? document.body.innerText : '';
                            const bars = Array.from(document.querySelectorAll('[role="progressbar"]')).map(el => ({
                                now: el.getAttribute('aria-valuenow'),
                                max: el.getAttribute('aria-valuemax') || '100',
                                label: el.getAttribute('aria-label') || ''
                            }));
                            return { text: txt, bars: bars, title: document.title || '' };
                        }"""
                    )
                    raw_text = snap.get("text") or ""
                    progressbars = snap.get("bars") or []
                    body_lines = [
                        re.sub(r"[\u202f\xa0\s]+", " ", ln).strip()
                        for ln in raw_text.splitlines()
                        if ln.strip()
                    ]

                    cand = _parse_gemini_usage_dom(body_lines, progressbars)
                    if cand is not None:
                        if (cand["five_hour_used_pct"] == 0.0 or cand["weekly_used_pct"] == 0.0) and (time.time() - start_wait) < 3.0:
                            page.wait_for_timeout(350)
                            snap2 = page.evaluate(
                                """() => ({
                                    text: document.body ? document.body.innerText : '',
                                    bars: Array.from(document.querySelectorAll('[role="progressbar"]')).map(el => ({
                                        now: el.getAttribute('aria-valuenow'),
                                        max: el.getAttribute('aria-valuemax') || '100',
                                        label: el.getAttribute('aria-label') || ''
                                    }))
                                })"""
                            )
                            body_lines = [
                                re.sub(r"[\u202f\xa0\s]+", " ", ln).strip()
                                for ln in (snap2.get("text") or "").splitlines()
                                if ln.strip()
                            ]
                            progressbars = snap2.get("bars") or []
                            cand2 = _parse_gemini_usage_dom(body_lines, progressbars)
                            if cand2 is not None:
                                cand = cand2
                        parsed = cand
                        break

                    if (time.time() - start_wait) >= 3.5:
                        joined_low = " ".join(body_lines).lower()
                        if ("sign in" in joined_low) and ("usage" not in joined_low or "limit" not in joined_low):
                            return {"status": "auth_required", "reason": "Sign in required"}

                    page.wait_for_timeout(250)

                try:
                    with open(GEMINI_WEB_LAST_DOM_PATH, "w", encoding="utf-8") as df:
                        json.dump(
                            {
                                "polled_at": datetime.now().astimezone().isoformat(),
                                "url": final_url,
                                "lines": body_lines[:120],
                                "progressbars": progressbars,
                                "parsed": parsed,
                            },
                            df,
                            indent=2,
                        )
                    os.chmod(GEMINI_WEB_LAST_DOM_PATH, 0o600)
                except Exception:
                    pass

                if parsed is not None:
                    return {"status": "ok", "metrics": parsed}
                if "/usage" not in final_url.lower():
                    return {"status": "auth_required", "reason": "Redirected away from /usage"}
                return {"status": "parse_empty", "url": final_url}
            finally:
                ctx.close()
    except Exception as e:
        return {"status": "error", "message": str(e)}
    finally:
        try:
            fcntl.flock(lock_fd, fcntl.LOCK_UN)
        except Exception:
            pass
        lock_fd.close()


def _get_latest_gemini_chat_mtime():
    """Fallback filesystem mtime check on Gemini.app's local ChatStore SQLite WAL."""
    pattern = os.path.expanduser("~/Library/Caches/com.google.GeminiMacOS/Gemini/user*/ChatInfo2.store*")
    latest = 0.0
    for p in glob.glob(pattern):
        try:
            mt = os.path.getmtime(p)
            if mt > latest:
                latest = mt
        except Exception:
            pass
    return round(latest, 3)


def _get_gemini_chat_store_stats(now_ts):
    """
    Reads unencrypted turn timestamps & counts from Gemini.app's local CoreData SQLite store
    (`~/Library/Caches/com.google.GeminiMacOS/Gemini/user*/ChatInfo2.store`, `?mode=ro`, <1ms).
    CoreData epoch offset is 978307200.0 (2001-01-01T00:00:00Z).
    """
    COREDATA_EPOCH = 978307200.0
    stats = {
        "turns_5h": 0,
        "turns_7d": 0,
        "latest_user_turn_ts": 0.0,
        "latest_any_turn_ts": 0.0,
    }
    stores = sorted(glob.glob(os.path.expanduser("~/Library/Caches/com.google.GeminiMacOS/Gemini/user*/ChatInfo2.store")))
    if not stores:
        return stats
    cd_now = now_ts - COREDATA_EPOCH
    for p in stores:
        try:
            conn = sqlite3.connect(f"file:{p}?mode=ro", uri=True, timeout=0.5)
            try:
                r5 = conn.execute(
                    "SELECT COUNT(*), COALESCE(MAX(ZCREATEDTIME), 0) FROM ZCHATMESSAGESTOREDMODEL WHERE ZISUSERTURN = 1 AND ZCREATEDTIME >= ?",
                    (cd_now - 18000.0,),
                ).fetchone()
                r7 = conn.execute(
                    "SELECT COUNT(*), COALESCE(MAX(ZCREATEDTIME), 0) FROM ZCHATMESSAGESTOREDMODEL WHERE ZISUSERTURN = 1 AND ZCREATEDTIME >= ?",
                    (cd_now - 604800.0,),
                ).fetchone()
                r_any = conn.execute(
                    "SELECT COALESCE(MAX(ZCREATEDTIME), 0) FROM ZCHATMESSAGESTOREDMODEL WHERE ZCREATEDTIME >= ?",
                    (cd_now - 604800.0,),
                ).fetchone()
                if r5:
                    stats["turns_5h"] += int(r5[0] or 0)
                    if r5[1] and float(r5[1]) > 0:
                        stats["latest_user_turn_ts"] = max(stats["latest_user_turn_ts"], round(float(r5[1]) + COREDATA_EPOCH, 3))
                if r7:
                    stats["turns_7d"] += int(r7[0] or 0)
                    if r7[1] and float(r7[1]) > 0:
                        stats["latest_user_turn_ts"] = max(stats["latest_user_turn_ts"], round(float(r7[1]) + COREDATA_EPOCH, 3))
                if r_any and r_any[0] and float(r_any[0]) > 0:
                    stats["latest_any_turn_ts"] = max(stats["latest_any_turn_ts"], round(float(r_any[0]) + COREDATA_EPOCH, 3))
            finally:
                conn.close()
        except Exception:
            pass
    return stats


def _count_gemini_chat_turns_since(since_epoch_ts):
    """Counts user turns in `ChatInfo2.store` strictly after `since_epoch_ts` (<1ms, read-only)."""
    COREDATA_EPOCH = 978307200.0
    stores = sorted(glob.glob(os.path.expanduser("~/Library/Caches/com.google.GeminiMacOS/Gemini/user*/ChatInfo2.store")))
    if not stores:
        return 0
    cd_since = since_epoch_ts - COREDATA_EPOCH
    total = 0
    for p in stores:
        try:
            conn = sqlite3.connect(f"file:{p}?mode=ro", uri=True, timeout=0.5)
            try:
                row = conn.execute(
                    "SELECT COUNT(*) FROM ZCHATMESSAGESTOREDMODEL WHERE ZISUSERTURN = 1 AND ZCREATEDTIME > ?",
                    (cd_since,),
                ).fetchone()
                if row and row[0]:
                    total += int(row[0])
            finally:
                conn.close()
        except Exception:
            pass
    return total


def poll_gemini_chat_usage(cfg, force_refresh=False, close_signin_if_open=False, on_battery=False):
    """
    Headless `https://gemini.google.com/usage` Gemini Chat Usage Tracker:
      - When `hud_show_gemini_chat` is False (disabled in Settings) and not `force_refresh`,
        returns immediately with zero browser or SQLite work.
      - When enabled:
        1. Uses sub-millisecond `ChatInfo2.store` turn checks + `Cookies` mtime + TTL gating
           (`300s` on AC / `900s` on Battery) to decide when a headless web refresh is needed.
        2. Polls `https://gemini.google.com/usage` 100% headlessly via Playwright (`channel="chrome"`)
           with zero visible windows, zero focus steal, and zero Accessibility permissions.
    """
    if not cfg.get("hud_show_gemini_chat", False) and not force_refresh:
        return {
            "source": "disabled",
            "web_signed_in": True,
            "signin_chrome_pid": 0,
            "ax_trusted": True,
            "gemini_app_running": False,
            "is_stale": False,
            "sync_badge": "OFF",
            "updated_label": "Disabled in Settings",
            "five_hour_used": 0,
            "five_hour_budget": 250,
            "five_hour_remaining": 250,
            "five_hour_used_pct": 0.0,
            "five_hour_remaining_pct": 100.0,
            "five_hour_reset_label": "Awaiting web sync",
            "five_hour_reset_seconds": 18000,
            "five_hour_burn_pct_per_hour": 0.0,
            "five_hour_pace_ratio": 0.0,
            "five_hour_peak_pace_ratio": 0.0,
            "five_hour_eta_seconds": -1,
            "five_hour_projected_rem_pct": 100.0,
            "five_hour_will_exhaust": False,
            "weekly_used": 0,
            "weekly_budget": 1750,
            "weekly_remaining": 1750,
            "weekly_used_pct": 0.0,
            "weekly_remaining_pct": 100.0,
            "weekly_reset_label": "Awaiting web sync",
            "weekly_reset_seconds": 604800,
        }

    now_local = datetime.now().astimezone()
    now_ts = now_local.timestamp()
    chat_mtime = _get_latest_gemini_chat_mtime()
    cookies_mtime = _get_gemini_web_cookies_mtime()
    store_stats = _get_gemini_chat_store_stats(now_ts)
    idle_web_ttl = 900.0 if on_battery else 300.0

    cached = {
        "source": "awaiting_web_signin",
        "web_signed_in": False,
        "polled_at_ts": 0.0,
        "cookies_mtime": 0.0,
        "chat_store_mtime": 0.0,
        "latest_user_turn_ts": 0.0,
        "latest_any_turn_ts": 0.0,
        "updated_label": "Sign in once to sync web usage",
        "five_hour_used_pct": 0.0,
        "five_hour_reset_label": "Awaiting web sync",
        "five_hour_reset_iso": "",
        "weekly_used_pct": 0.0,
        "weekly_reset_label": "Awaiting web sync",
        "weekly_reset_iso": "",
    }
    if os.path.exists(GEMINI_CHAT_CACHE_PATH):
        try:
            with open(GEMINI_CHAT_CACHE_PATH, "r", encoding="utf-8") as f:
                disk_c = json.load(f)
                if disk_c.get("source") == "gemini_web_headless":
                    cached.update(disk_c)
        except Exception:
            pass

    signin_pids = _get_gemini_signin_chrome_pids()
    signin_pid = signin_pids[0] if signin_pids else 0

    reset_crossed = False
    for iso_k in ("five_hour_reset_iso", "weekly_reset_iso"):
        iso_v = cached.get(iso_k) or ""
        if iso_v:
            try:
                dt_r = datetime.fromisoformat(iso_v)
                if dt_r.timestamp() <= now_ts and float(cached.get("polled_at_ts", 0.0)) < dt_r.timestamp():
                    reset_crossed = True
            except Exception:
                pass

    latest_turn_ts = max(store_stats["latest_user_turn_ts"], store_stats["latest_any_turn_ts"])
    last_synced_ts = max(
        float(cached.get("latest_user_turn_ts", 0.0)),
        float(cached.get("latest_any_turn_ts", 0.0)),
        float(cached.get("polled_at_ts", 0.0)),
    )
    has_new_chat_turn = (
        (latest_turn_ts > last_synced_ts + 0.5)
        or (latest_turn_ts == 0.0 and chat_mtime > max(float(cached.get("chat_store_mtime", 0.0)), float(cached.get("polled_at_ts", 0.0))) + 0.5)
    )
    recent_turn_settle = (
        latest_turn_ts > 0.0
        and (now_ts - latest_turn_ts) <= 90.0
        and (now_ts - float(cached.get("polled_at_ts", 0.0))) >= 22.0
    )
    cookies_updated = (cookies_mtime > 0.0 and cookies_mtime > float(cached.get("cookies_mtime", 0.0)) + 0.5)
    was_signed_in = bool(cached.get("web_signed_in", False))

    if was_signed_in:
        should_poll_web = (
            force_refresh
            or close_signin_if_open
            or cookies_updated
            or has_new_chat_turn
            or recent_turn_settle
            or reset_crossed
            or ((now_ts - float(cached.get("polled_at_ts", 0.0))) >= idle_web_ttl)
        )
    else:
        should_poll_web = bool(force_refresh or close_signin_if_open or cookies_updated)

    live_parsed = None
    if should_poll_web:
        res = _poll_gemini_web_headless(
            force_close_signin=bool(close_signin_if_open),
            blocking_lock=bool(force_refresh or close_signin_if_open),
        )
        web_status = res.get("status", "error")
        if web_status == "signing_in":
            signin_pid = int(res.get("signin_pid") or signin_pid or 0)
        elif web_status == "ok":
            signin_pid = 0
            live_parsed = res.get("metrics")
        elif web_status == "auth_required":
            signin_pid = 0
            cached["web_signed_in"] = False
            cached["cookies_mtime"] = _get_gemini_web_cookies_mtime()
            try:
                with open(GEMINI_CHAT_CACHE_PATH, "w", encoding="utf-8") as f:
                    json.dump(cached, f, indent=2)
            except Exception:
                pass

    if live_parsed:
        r5_secs, r5_iso = _parse_gemini_chat_reset_str(live_parsed["five_hour_reset_label"], now_local)
        r7_secs, r7_iso = _parse_gemini_chat_reset_str(live_parsed["weekly_reset_label"], now_local)
        fresh_stats = _get_gemini_chat_store_stats(time.time())
        cached.update(
            {
                "source": "gemini_web_headless",
                "web_signed_in": True,
                "polled_at_ts": time.time(),
                "cookies_mtime": _get_gemini_web_cookies_mtime(),
                "chat_store_mtime": _get_latest_gemini_chat_mtime(),
                "latest_user_turn_ts": fresh_stats["latest_user_turn_ts"],
                "latest_any_turn_ts": fresh_stats["latest_any_turn_ts"],
                "updated_label": live_parsed["updated_label"],
                "five_hour_used_pct": live_parsed["five_hour_used_pct"],
                "five_hour_reset_label": live_parsed["five_hour_reset_label"],
                "five_hour_reset_iso": r5_iso or cached.get("five_hour_reset_iso", ""),
                "weekly_used_pct": live_parsed["weekly_used_pct"],
                "weekly_reset_label": live_parsed["weekly_reset_label"],
                "weekly_reset_iso": r7_iso or cached.get("weekly_reset_iso", ""),
            }
        )
        try:
            with open(GEMINI_CHAT_CACHE_PATH, "w", encoding="utf-8") as f:
                json.dump(cached, f, indent=2)
        except Exception:
            pass

    web_signed_in = bool(cached.get("web_signed_in", False))
    web_5h_budget = max(1, int(cfg.get("five_hour_web_prompt_budget", 250)))
    web_7d_budget = max(1, int(cfg.get("weekly_web_prompt_budget", 1750)))
    is_stale = bool(web_signed_in and has_new_chat_turn and not live_parsed)

    r5_secs, _ = _parse_gemini_chat_reset_str(cached.get("five_hour_reset_label", ""), now_local)
    if cached.get("five_hour_reset_iso"):
        try:
            dt5 = datetime.fromisoformat(cached["five_hour_reset_iso"])
            diff5 = int((dt5 - now_local).total_seconds())
            if diff5 <= 0 and not live_parsed and web_signed_in:
                dt5_prev_boundary = dt5
                while dt5 <= now_local:
                    dt5_prev_boundary = dt5
                    dt5 = dt5 + timedelta(hours=5)
                turns_after_reset = _count_gemini_chat_turns_since(dt5_prev_boundary.timestamp())
                r5_secs = max(0, int((dt5 - now_local).total_seconds()))
                cached["five_hour_reset_iso"] = dt5.isoformat()
                cached["five_hour_reset_label"] = f"Resets at {dt5.strftime('%-I:%M %p')}"
                if turns_after_reset == 0:
                    cached["five_hour_used_pct"] = 0.0
                    is_stale = False
                else:
                    cached["five_hour_used_pct"] = round(min(100.0, (turns_after_reset / float(web_5h_budget)) * 100.0), 1)
                    is_stale = True
                try:
                    with open(GEMINI_CHAT_CACHE_PATH, "w", encoding="utf-8") as f:
                        json.dump(cached, f, indent=2)
                except Exception:
                    pass
            else:
                r5_secs = max(0, diff5)
        except Exception:
            pass

    r7_secs, _ = _parse_gemini_chat_reset_str(cached.get("weekly_reset_label", ""), now_local)
    if cached.get("weekly_reset_iso"):
        try:
            dt7 = datetime.fromisoformat(cached["weekly_reset_iso"])
            diff7 = int((dt7 - now_local).total_seconds())
            if diff7 <= 0 and not live_parsed and web_signed_in:
                dt7_prev_boundary = dt7
                while dt7 <= now_local:
                    dt7_prev_boundary = dt7
                    dt7 = dt7 + timedelta(days=7)
                turns_after_wk = _count_gemini_chat_turns_since(dt7_prev_boundary.timestamp())
                r7_secs = max(0, int((dt7 - now_local).total_seconds()))
                cached["weekly_reset_iso"] = dt7.isoformat()
                cached["weekly_reset_label"] = f"Resets {dt7.strftime('%b %-d')} at {dt7.strftime('%-I:%M %p')}"
                if turns_after_wk == 0:
                    cached["weekly_used_pct"] = 0.0
                else:
                    cached["weekly_used_pct"] = round(min(100.0, (turns_after_wk / float(web_7d_budget)) * 100.0), 1)
                    is_stale = True
            else:
                r7_secs = max(0, diff7)
        except Exception:
            pass

    used_5h_pct = round(min(100.0, max(0.0, float(cached.get("five_hour_used_pct", 0.0)))), 1) if web_signed_in else 0.0
    rem_5h_pct = round(max(0.0, 100.0 - used_5h_pct), 1)
    used_7d_pct = round(min(100.0, max(0.0, float(cached.get("weekly_used_pct", 0.0)))), 1) if web_signed_in else 0.0
    rem_7d_pct = round(max(0.0, 100.0 - used_7d_pct), 1)

    if used_5h_pct <= 0.0 or r5_secs <= 0:
        burn_5h_hr = 0.0
        pace_5h = 0.0
        eta_5h_secs = -1
        proj_5h_rem = rem_5h_pct
        will_kill_5h = False
    else:
        rem_5h_hrs = max(0.10, r5_secs / 3600.0)
        elapsed_5h_hrs = max(0.25, 5.0 - (r5_secs / 3600.0))
        burn_5h_hr = round(used_5h_pct / elapsed_5h_hrs, 2)
        sust_5h_hr = round(rem_5h_pct / rem_5h_hrs, 2) if rem_5h_pct > 0 else 0.01
        pace_5h = round(burn_5h_hr / max(0.25, sust_5h_hr), 2)
        eta_5h_secs = int(round((rem_5h_pct / burn_5h_hr) * 3600.0)) if (burn_5h_hr >= 0.2 and rem_5h_pct > 0) else -1
        proj_5h_rem = round(max(0.0, min(100.0, rem_5h_pct - burn_5h_hr * rem_5h_hrs)), 1)
        will_kill_5h = bool(eta_5h_secs > 0 and r5_secs > 0 and eta_5h_secs < r5_secs)

    vu_decay_min = int(cfg.get("vu_peak_decay_minutes", 60))
    peak_pace_5h = _update_vu_peak_hold("chat_5h", pace_5h, rem_5h_pct, now_ts, seed_peak=pace_5h * 1.35, decay_minutes=vu_decay_min)

    real_5h_turns = store_stats["turns_5h"]
    real_7d_turns = store_stats["turns_7d"]

    if signin_pid > 0:
        sync_badge = "SIGNING IN"
        display_updated = "Sign in & click SYNC (or close window)"
    elif not web_signed_in:
        sync_badge = "SIGN IN"
        display_updated = "Click SIGN IN once for headless web sync"
    elif is_stale:
        sync_badge = "SYNC NEEDED"
        display_updated = "Syncing latest turn..."
    else:
        sync_badge = "LIVE WEB"
        last_poll_age_min = int(max(0.0, now_ts - float(cached.get("polled_at_ts", 0.0))) // 60) if float(cached.get("polled_at_ts", 0.0)) > 0 else -1
        if live_parsed:
            display_updated = live_parsed["updated_label"]
        elif last_poll_age_min == 0:
            display_updated = "Synced just now (headless)"
        elif 0 < last_poll_age_min < 60:
            display_updated = f"Synced {last_poll_age_min}m ago (headless)"
        elif last_poll_age_min >= 60:
            display_updated = f"Synced {last_poll_age_min // 60}h ago (headless)"
        else:
            display_updated = cached.get("updated_label", "Synced via web")

    return {
        "source": cached.get("source", "awaiting_web_signin"),
        "web_signed_in": web_signed_in,
        "signin_chrome_pid": signin_pid,
        "ax_trusted": True,
        "gemini_app_running": True,
        "is_stale": is_stale,
        "sync_badge": sync_badge,
        "updated_label": display_updated,
        "five_hour_used": real_5h_turns,
        "five_hour_budget": web_5h_budget,
        "five_hour_remaining": max(0, web_5h_budget - real_5h_turns),
        "five_hour_used_pct": used_5h_pct,
        "five_hour_remaining_pct": rem_5h_pct,
        "five_hour_reset_label": cached.get("five_hour_reset_label", "Sign in to sync") if web_signed_in else "Sign in once -> SYNC",
        "five_hour_reset_seconds": r5_secs,
        "five_hour_burn_pct_per_hour": burn_5h_hr,
        "five_hour_pace_ratio": pace_5h,
        "five_hour_peak_pace_ratio": peak_pace_5h,
        "five_hour_eta_seconds": eta_5h_secs,
        "five_hour_projected_rem_pct": proj_5h_rem,
        "five_hour_will_exhaust": will_kill_5h,
        "weekly_used": real_7d_turns,
        "weekly_budget": web_7d_budget,
        "weekly_remaining": max(0, web_7d_budget - real_7d_turns),
        "weekly_used_pct": used_7d_pct,
        "weekly_remaining_pct": rem_7d_pct,
        "weekly_reset_label": cached.get("weekly_reset_label", "Sign in to sync") if web_signed_in else "gemini.google.com/usage",
        "weekly_reset_seconds": r7_secs,
    }


def _update_vu_peak_hold(channel_key, current_pace, rem_pct, now_ts, seed_peak=0.0, decay_minutes=60):
    """
    Studio VU Meter Peak-Hold Attack/Decay Engine:
      - Instantaneous Attack: when `attack_pace >= prev_peak`, the VU limit line moves up
        lock-step with the leading edge / active burst (`peak = attack_pace`).
      - Configurable Slow VU Retraction (`decay_minutes` = 15 | 30 | 60 | 120 | 0=Hold):
        when `current_pace < prev_peak`, the VU limit line slowly retracts toward the leading
        edge of the inner burn ring over `decay_minutes` (4-decimal state precision so even
        10s polls on a 2h glacial drop smoothly advance without rounding stall).
      - Window Reset Auto-Clear: if `rem_pct` jumped up by >10%, resets the peak to `current_pace`.
    """
    state = {}
    if os.path.exists(VU_PEAK_CACHE_PATH):
        try:
            with open(VU_PEAK_CACHE_PATH, "r", encoding="utf-8") as f:
                state = json.load(f)
        except Exception:
            state = {}

    ch = state.get(channel_key, {})
    prev_peak = float(ch.get("peak", max(current_pace, seed_peak)))
    prev_ts = float(ch.get("ts", now_ts))
    prev_rem = float(ch.get("rem", rem_pct))

    # Window reset check: if remaining quota jumped up by >10%, clear old peak
    if rem_pct > prev_rem + 10.0:
        new_peak = max(current_pace, seed_peak)
    elif current_pace >= prev_peak:
        # Instantaneous VU attack: leading edge pushes the limit line up with it
        new_peak = current_pace
    elif decay_minutes <= 0:
        # Infinite Peak-Hold mode (`HOLD` until window reset)
        new_peak = max(prev_peak, current_pace)
    else:
        # Slow VU retraction over `decay_minutes`: draw back down toward `current_pace`
        dt_sec = max(0.0, min(7200.0, now_ts - prev_ts))
        tau_sec = max(300.0, float(decay_minutes) * 60.0)
        decay_factor = math.exp(-dt_sec / tau_sec)
        linear_bleed = (dt_sec / tau_sec) * 0.22
        retracted = current_pace + (prev_peak - current_pace) * decay_factor - linear_bleed
        new_peak = max(current_pace, retracted)

    state[channel_key] = {
        "peak": round(new_peak, 4),
        "ts": round(now_ts, 1),
        "rem": round(rem_pct, 1),
    }
    try:
        with open(VU_PEAK_CACHE_PATH, "w", encoding="utf-8") as f:
            json.dump(state, f, indent=2)
    except Exception:
        pass
    return round(new_peak, 3)


def load_credit_ledger():
    if os.path.exists(LEDGER_PATH):
        try:
            with open(LEDGER_PATH, "r", encoding="utf-8") as f:
                return json.load(f)
        except Exception:
            pass
    return {
        "subscription": "Google AI Ultra 5x",
        "updated_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "pools": {
            "google_flow_creative_web_credits": {
                "current_cycle_month": datetime.now().strftime("%Y-%m"),
                "clips_generated_in_flow_ui": 0,
            },
            "gdp_cloud_ai_studio_credits": {
                "monthly_grant_usd": 0.0,
                "grants": [],
                "transactions": [],
            },
        },
    }


def save_credit_ledger(ledger):
    ledger["updated_at"] = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    os.makedirs(os.path.dirname(LEDGER_PATH), exist_ok=True)
    with open(LEDGER_PATH, "w", encoding="utf-8") as f:
        json.dump(ledger, f, indent=2)


def _compute_prepay_wallet(gdp, bq_sync, grants):
    """
    Computes live `Prepay - AI Studio` cash wallet balance:
      - Stage 1 (`CREDIT_TYPE_MONTHLY` $40/mo) absorbs Gemini API spend first (tax-free).
      - Stage 2 (`Prepay - AI Studio` cash wallet) absorbs uncredited Gemini API spend + 1% state sales tax.
      - Reconciles seamlessly across BigQuery export lag and Console `synced_balance_usd` anchors without double-counting.
    """
    pw = gdp.get("prepay_wallet") or {}
    deposited_usd = round(float(pw.get("total_deposited_usd", 0.0)), 2)
    tax_rate = float(pw.get("tax_rate", 0.01))
    settled_overflow = float(bq_sync.get("settled_uncredited_overflow_usd", 0.0))
    unsettled_map = bq_sync.get("unsettled_by_model") or {}
    pure_unsettled = sum(
        float(v.get("usd", 0.0)) for k, v in unsettled_map.items() if k != "[BQ Uncredited Overflow]"
    )
    gdp_settled_avail = sum(
        float(g.get("settled_remaining_usd", g.get("remaining_usd", 0.0)))
        for g in grants
        if "FreeTrial" not in g.get("credit_id", "")
    )
    rem_unsettled_cash = max(0.0, pure_unsettled - gdp_settled_avail)
    bq_cash_used_with_tax = round((settled_overflow + rem_unsettled_cash) * (1.0 + tax_rate), 2)

    anchor_total_used_with_tax = 0.0
    if pw.get("synced_balance_usd") is not None and pw.get("synced_at_utc"):
        anchor_used = max(0.0, round(deposited_usd - float(pw["synced_balance_usd"]), 4))
        sync_iso = str(pw["synced_at_utc"])
        live_calls = bq_sync.get("live_monitoring_calls") or []
        post_sync_unsettled = sum(
            float(mc.get("cost_usd", 0.0))
            for mc in live_calls
            if not mc.get("settled") and str(mc.get("utc", "")) > sync_iso
        )
        post_sync_cash = max(0.0, post_sync_unsettled - gdp_settled_avail)
        anchor_total_used_with_tax = round(anchor_used + post_sync_cash * (1.0 + tax_rate), 2)

    used_with_tax = round(max(bq_cash_used_with_tax, anchor_total_used_with_tax), 2)
    remaining = max(0.0, round(deposited_usd - used_with_tax, 2))
    return {
        "deposited_usd": deposited_usd,
        "used_with_tax_usd": used_with_tax,
        "remaining_usd": remaining,
        "tax_rate_pct": round(tax_rate * 100.0, 2),
        "synced_at_utc": str(pw.get("synced_at_utc", "")),
    }


def poll_cloud_and_bq(ledger, force_cloud=False, ttl_sec=180):
    now_ts = datetime.now(timezone.utc).timestamp()
    if not force_cloud and os.path.exists(BQ_CACHE_PATH):
        try:
            with open(BQ_CACHE_PATH, "r", encoding="utf-8") as f:
                cached = json.load(f)
            if now_ts - cached.get("_cached_at_ts", 0) < ttl_sec:
                return cached
        except Exception:
            pass

    bq_sync = {"status": "local_ledger_only"}
    result = {
        "_cached_at_ts": now_ts,
        "_cached_at_iso": datetime.now().astimezone().isoformat(),
        "bq_sync": bq_sync,
    }
    try:
        with open(BQ_CACHE_PATH, "w", encoding="utf-8") as f:
            json.dump(result, f, indent=2)
    except Exception:
        pass
    return result


def _record_and_calc_velocity(
    now_ts,
    pct_rem_5h,
    pct_rem_7d,
    reset_5h_secs,
    reset_7d_secs,
    windows,
    vu_decay_minutes=60,
    latest_turn_ts=0.0,
    history_path=QUOTA_HISTORY_PATH,
    vu_prefix="agy",
):
    """
    Maintains a rolling 6h local ring buffer of `(ts, rem_5h, rem_7d)` samples (`0` tokens)
    and drives BOTH `5h` and `7d` (Weekly) 270° tachometers as live engine throttles against
    their respective remaining quota tanks, with smooth exponential flywheel coast-down to
    `0.0x` idle when hands are off the wheel (while VU Peak-Hold remembers peak RPM):
      - `burn_pct_per_hour`: current live utilization burn speed (%/hr)
      - `eta_exhaustion_seconds`: how long at this exact pace until 0% (`-1` if idle/sustainable)
      - `projected_rem_at_reset_pct`: what % will still be left when the reset timer hits 0:00
      - `pace_ratio`: live burn rate divided by sustainable rate (`<= 1.0` = SAFE, `> 1.0` = WILL EXHAUST EARLY)
      - `will_exhaust_before_reset`: boolean warning flag
    """
    samples = []
    if os.path.exists(history_path):
        try:
            with open(history_path, "r", encoding="utf-8") as f:
                samples = json.load(f)
        except Exception:
            samples = []

    # Prune >6h old samples and append current sample if >= 20s since last
    samples = [s for s in samples if now_ts - float(s.get("ts", 0)) <= 21600]
    if not samples or (now_ts - float(samples[-1].get("ts", 0))) >= 20:
        samples.append({"ts": round(now_ts, 1), "r5": pct_rem_5h, "r7": pct_rem_7d})
        try:
            with open(history_path, "w", encoding="utf-8") as f:
                json.dump(samples[-360:], f)
        except Exception:
            pass

    # Detect most recent server-side quota drop timestamp (catches inline/tab usage too)
    last_drop_ts = 0.0
    for idx in range(1, len(samples)):
        prev_s = samples[idx - 1]
        cur_s = samples[idx]
        if (float(prev_s.get("r5", 100.0)) - float(cur_s.get("r5", 100.0))) > 0.05 or (
            float(prev_s.get("r7", 100.0)) - float(cur_s.get("r7", 100.0))
        ) > 0.05:
            last_drop_ts = max(last_drop_ts, float(cur_s.get("ts", 0.0)))

    last_active_ts = max(float(latest_turn_ts or 0.0), last_drop_ts)
    idle_sec = max(0.0, now_ts - last_active_ts) if last_active_ts > 0 else 999999.0
    # Hold steady for 5m between prompts; then gentle 15m flywheel coast-down
    if idle_sec <= 300.0:
        coast_factor = 1.0
    else:
        coast_factor = math.exp(-(idle_sec - 300.0) / 900.0)

    def _wtok(win_dict):
        if not win_dict:
            return 0.0
        wt = win_dict.get("weighted_tokens")
        if wt is not None:
            return float(wt)
        in_t = float(win_dict.get("input_tokens") or 0)
        ca_t = float(win_dict.get("cache_read_tokens") or 0)
        out_t = float(win_dict.get("output_tokens") or 0)
        if in_t + ca_t + out_t > 0:
            return in_t + 0.1 * ca_t + 4.0 * out_t
        return float(win_dict.get("total_tokens") or 0)

    active_workers = int(windows.get("24h", {}).get("active_workers", 0))
    avg_turn_sec = float(windows.get("24h", {}).get("avg_turn_sec", 0.0))
    avg_wtok_per_turn = float(windows.get("24h", {}).get("avg_wtok_per_turn", 0.0))

    wtok_1h = _wtok(windows.get("1h"))
    wtok_30m = _wtok(windows.get("30m")) if "30m" in windows else (wtok_1h * 0.5)
    wtok_10m = _wtok(windows.get("10m")) if "10m" in windows else (wtok_30m / 3.0)
    # Quota-weighted throughput across all parallel workers (1.0x in + 0.1x cache + 4.0x out).
    # Single-worker stays calm (70% 1h / 30% 30m). Multi-worker (>=2) gets faster inner-RPM spool-up
    # from the 10m aggregate stream while keeping sustained burn & will_exhaust steady.
    w30_weight = 0.50 if active_workers >= 2 else 0.30
    w1h_weight = 1.0 - w30_weight
    sustained_wtok_hr = (wtok_1h * w1h_weight) + (min(wtok_30m * 2.0, wtok_1h * 1.65 + 400_000.0) * w30_weight)
    spool_10m_wtok_hr = min(wtok_10m * 6.0, max(wtok_30m * 3.5, wtok_1h * 2.5, 1_500_000.0)) if active_workers >= 2 else 0.0
    burst_wtok_hr = min(sustained_wtok_hr * 1.65, max(wtok_10m * 3.0, sustained_wtok_hr * 1.25))

    # 1. 5-Hour Live Throttle Calculation (15–45m & 30–90m Sustained Slope; damp integer quantization)
    obs_5h_candidates = []
    for lo_sec, hi_sec, min_dt, min_drop in ((900, 2700, 0.25, 1.5), (1800, 5400, 0.45, 1.5)):
        bucket = [s for s in samples if lo_sec <= (now_ts - s["ts"]) <= hi_sec]
        if bucket:
            anchor = bucket[0]
            dt_hr = (now_ts - anchor["ts"]) / 3600.0
            drop = float(anchor["r5"]) - pct_rem_5h
            if dt_hr >= min_dt and drop >= min_drop:
                eff_drop = max(0.0, drop - 0.5) if (drop < 5.0 and dt_hr < 0.75) else drop
                obs_5h_candidates.append(eff_drop / dt_hr)

    obs_5h_rate_per_hr = (sum(obs_5h_candidates) / len(obs_5h_candidates)) if obs_5h_candidates else None

    used_5h_pct = max(0.0, 100.0 - pct_rem_5h)
    wtok_5h = max(1.0, _wtok(windows.get("5h")))
    rem_5h_hrs_to_reset = max(0.05, reset_5h_secs / 3600.0) if reset_5h_secs > 0 else 5.0
    elapsed_5h_hrs = max(0.75, 5.0 - rem_5h_hrs_to_reset) if reset_5h_secs > 0 else 1.5
    avg_5h_rate_per_hr = used_5h_pct / elapsed_5h_hrs
    if used_5h_pct > 0.2 and windows["5h"]["turns"] > 0:
        raw_est_5h = used_5h_pct * (sustained_wtok_hr / wtok_5h)
        # Parallel workers legitimately multiply throughput; scale guardrail smoothly with concurrency
        worker_headroom = 2.4 + min(2.0, max(0, active_workers - 1) * 0.65)
        est_5h_cap = max(avg_5h_rate_per_hr * worker_headroom, obs_5h_rate_per_hr or 0.0, 6.0)
        est_5h_rate_per_hr = min(raw_est_5h, est_5h_cap)
        burst_10m_rate_per_hr = min(used_5h_pct * (burst_wtok_hr / wtok_5h), est_5h_cap * 1.45) * coast_factor
    else:
        est_5h_rate_per_hr = 0.0
        burst_10m_rate_per_hr = 0.0

    if obs_5h_rate_per_hr is not None and est_5h_rate_per_hr > 0.0:
        # When parallel workers spin up, trust weighted token surge (45%) alongside observed drop (55%)
        est_w5 = 0.45 if active_workers >= 2 else 0.35
        base_5h_hr = (obs_5h_rate_per_hr * (1.0 - est_w5)) + (est_5h_rate_per_hr * est_w5)
    else:
        base_5h_hr = obs_5h_rate_per_hr if obs_5h_rate_per_hr is not None else est_5h_rate_per_hr
    raw_burn_5h_hr = base_5h_hr * coast_factor
    burn_5h_hr = round(raw_burn_5h_hr, 2) if raw_burn_5h_hr >= 0.05 else 0.0
    sustainable_5h_hr = round(pct_rem_5h / rem_5h_hrs_to_reset, 2) if pct_rem_5h > 0 else 0.01
    # Multi-worker inner-RPM spool-up: rev inner tach faster when >=2 parallel workers are active
    # without making `will_exhaust_before_reset` trigger-happy on short bursts.
    if active_workers >= 2 and spool_10m_wtok_hr > 0 and used_5h_pct > 0.2 and wtok_5h > 0:
        spool_5h_hr = min(used_5h_pct * (spool_10m_wtok_hr / wtok_5h), est_5h_cap * 1.35) * coast_factor
        spool_w = min(0.45, 0.20 + (active_workers - 2) * 0.12)
        rpm_burn_5h_hr = max(burn_5h_hr, (burn_5h_hr * (1.0 - spool_w)) + (spool_5h_hr * spool_w))
    else:
        rpm_burn_5h_hr = burn_5h_hr
    pace_ratio_5h = round(rpm_burn_5h_hr / max(0.25, sustainable_5h_hr), 2) if rpm_burn_5h_hr > 0 else 0.0
    burst_seed_5h = round(max(rpm_burn_5h_hr * 1.20, burst_10m_rate_per_hr) / max(0.25, sustainable_5h_hr), 3) if rpm_burn_5h_hr > 0 else pace_ratio_5h
    peak_pace_5h = _update_vu_peak_hold(
        f"{vu_prefix}_5h", pace_ratio_5h, pct_rem_5h, now_ts, seed_peak=burst_seed_5h, decay_minutes=vu_decay_minutes
    )

    if burn_5h_hr >= 0.15 and pct_rem_5h > 0:
        eta_5h_secs = int(round((pct_rem_5h / burn_5h_hr) * 3600.0))
    else:
        eta_5h_secs = -1

    proj_5h_at_reset = round(max(0.0, min(100.0, pct_rem_5h - burn_5h_hr * rem_5h_hrs_to_reset)), 1)
    will_kill_5h = bool(eta_5h_secs > 0 and reset_5h_secs > 0 and eta_5h_secs < reset_5h_secs * 0.95 and burn_5h_hr > sustainable_5h_hr * 1.05)

    # 2. Weekly (7d) Multi-Hour Throttle Calculation (1–6h Observed Slope + Quota-Weighted Token Rate)
    obs_7d_candidates = []
    for lo_sec, hi_sec, min_dt, min_drop in ((7200, 21600, 1.8, 1.5), (3600, 10800, 0.9, 1.5), (1800, 5400, 0.5, 2.5)):
        bucket_7 = [s for s in samples if lo_sec <= (now_ts - s["ts"]) <= hi_sec]
        if bucket_7:
            anchor_7 = bucket_7[0]
            dt_7_hr = (now_ts - anchor_7["ts"]) / 3600.0
            drop_7 = float(anchor_7["r7"]) - pct_rem_7d
            if dt_7_hr >= min_dt and drop_7 >= min_drop:
                eff_drop_7 = max(0.0, drop_7 - 0.5) if drop_7 <= 2.0 else drop_7
                obs_7d_candidates.append(eff_drop_7 / dt_7_hr)

    obs_7d_rate_per_hr = (sum(obs_7d_candidates) / len(obs_7d_candidates)) if obs_7d_candidates else None

    used_7d_pct = max(0.0, 100.0 - pct_rem_7d)
    wtok_7d = max(1.0, _wtok(windows.get("7d")))
    rem_7d_hrs_to_reset = max(0.1, reset_7d_secs / 3600.0) if reset_7d_secs > 0 else 168.0
    elapsed_7d_hrs = max(6.0, 168.0 - rem_7d_hrs_to_reset) if reset_7d_secs > 0 else 24.0
    avg_7d_rate_per_hr = used_7d_pct / elapsed_7d_hrs
    if used_7d_pct > 0.2 and windows["7d"]["turns"] > 0:
        wtok_5h_avg_hr = wtok_5h / 5.0
        blended_7d_wtok_hr = (wtok_5h_avg_hr * 0.65) + (sustained_wtok_hr * 0.35)
        raw_est_7d = used_7d_pct * (blended_7d_wtok_hr / wtok_7d)
        worker_headroom_7 = 3.0 + min(2.0, max(0, active_workers - 1) * 0.65)
        est_7d_cap = max(avg_7d_rate_per_hr * worker_headroom_7, obs_7d_rate_per_hr or 0.0, 0.25)
        est_7d_rate_per_hr = min(raw_est_7d, est_7d_cap)
        burst_10m_7d_per_hr = min(used_7d_pct * (burst_wtok_hr / wtok_7d), est_7d_cap * 1.45) * coast_factor
    else:
        est_7d_rate_per_hr = 0.0
        burst_10m_7d_per_hr = 0.0

    if obs_7d_rate_per_hr is not None and est_7d_rate_per_hr > 0.0:
        base_7d_hr = (obs_7d_rate_per_hr * 0.70) + (est_7d_rate_per_hr * 0.30)
    else:
        base_7d_hr = obs_7d_rate_per_hr if obs_7d_rate_per_hr is not None else est_7d_rate_per_hr
    raw_burn_7d_hr = base_7d_hr * coast_factor
    burn_7d_hr = round(raw_burn_7d_hr, 3) if raw_burn_7d_hr >= 0.012 else 0.0

    # Weekly cap spans multiple days: don't assume 24h/day non-stop coding without sleep!
    # Use a realistic ~10 active coding hrs/day duty cycle when >24h remain (blended with real 24h weighted share),
    # converging smoothly to 1:1 continuous hours on the final <16h sprint before reset.
    wtok_24h = _wtok(windows.get("24h"))
    real_24h_pct = (used_7d_pct * (wtok_24h / wtok_7d)) if (used_7d_pct > 0.2 and wtok_7d > 0) else 0.0
    if rem_7d_hrs_to_reset >= 24.0:
        active_hrs_per_day = 10.0
    elif rem_7d_hrs_to_reset <= 10.0:
        active_hrs_per_day = 24.0
    else:
        # Smooth ramp from 10 active hrs/day at >=24h left to 24 hrs/day at <=10h left
        t_ramp = (24.0 - rem_7d_hrs_to_reset) / 14.0
        active_hrs_per_day = 10.0 + t_ramp * 14.0

    est_daily_from_active = burn_7d_hr * active_hrs_per_day
    if real_24h_pct > 0.1 and rem_7d_hrs_to_reset >= 24.0:
        burn_7d_day = round((est_daily_from_active * 0.60) + (real_24h_pct * 0.40), 1)
    else:
        burn_7d_day = round(est_daily_from_active, 1)
    eff_7d_hr_for_pace = burn_7d_day / 24.0

    sustainable_7d_hr = round(pct_rem_7d / rem_7d_hrs_to_reset, 3) if pct_rem_7d > 0 else 0.01
    sustainable_7d_day = round(sustainable_7d_hr * 24.0, 1)
    if active_workers >= 2 and spool_10m_wtok_hr > 0 and used_7d_pct > 0.2 and wtok_7d > 0:
        spool_7d_hr = min(used_7d_pct * (spool_10m_wtok_hr / wtok_7d), est_7d_cap * 1.35) * coast_factor
        spool_7d_day = spool_7d_hr * active_hrs_per_day
        spool_w7 = min(0.40, 0.18 + (active_workers - 2) * 0.10)
        rpm_burn_7d_day = max(burn_7d_day, (burn_7d_day * (1.0 - spool_w7)) + (spool_7d_day * spool_w7))
    else:
        rpm_burn_7d_day = burn_7d_day
    pace_ratio_7d = round(rpm_burn_7d_day / max(1.2, sustainable_7d_day), 2) if rpm_burn_7d_day > 0 else 0.0
    burst_seed_7d = round(max((rpm_burn_7d_day / 24.0) * 1.20, (burst_10m_7d_per_hr * active_hrs_per_day) / 24.0) / max(0.05, sustainable_7d_hr), 3) if rpm_burn_7d_day > 0 else pace_ratio_7d
    peak_pace_7d = _update_vu_peak_hold(
        f"{vu_prefix}_7d", pace_ratio_7d, pct_rem_7d, now_ts, seed_peak=burst_seed_7d, decay_minutes=vu_decay_minutes
    )

    if eff_7d_hr_for_pace >= 0.02 and pct_rem_7d > 0:
        eta_7d_secs = int(round((pct_rem_7d / eff_7d_hr_for_pace) * 3600.0))
    else:
        eta_7d_secs = -1

    proj_7d_at_reset = round(max(0.0, min(100.0, pct_rem_7d - eff_7d_hr_for_pace * rem_7d_hrs_to_reset)), 1)
    will_kill_7d = bool(eta_7d_secs > 0 and reset_7d_secs > 0 and eta_7d_secs < reset_7d_secs * 0.95 and burn_7d_day > sustainable_7d_day * 1.05)

    # Estimated turns remaining at average weighted-token cost per turn
    est_turns_rem_5h = None
    if used_5h_pct >= 1.0 and avg_wtok_per_turn > 0 and wtok_5h > 0:
        pct_per_wtok_5h = used_5h_pct / wtok_5h
        pct_per_turn_5h = pct_per_wtok_5h * avg_wtok_per_turn
        if pct_per_turn_5h > 0.0005:
            est_turns_rem_5h = int(round(pct_rem_5h / pct_per_turn_5h))

    est_turns_rem_7d = None
    if used_7d_pct >= 1.0 and avg_wtok_per_turn > 0 and wtok_7d > 0:
        pct_per_wtok_7d = used_7d_pct / wtok_7d
        pct_per_turn_7d = pct_per_wtok_7d * avg_wtok_per_turn
        if pct_per_turn_7d > 0.0002:
            est_turns_rem_7d = int(round(pct_rem_7d / pct_per_turn_7d))

    return {
        "5h": {
            "burn_pct_per_hour": burn_5h_hr,
            "sustainable_pct_per_hour": sustainable_5h_hr,
            "pace_ratio": pace_ratio_5h,
            "peak_pace_ratio": peak_pace_5h,
            "eta_exhaustion_seconds": eta_5h_secs,
            "projected_rem_at_reset_pct": proj_5h_at_reset,
            "will_exhaust_before_reset": will_kill_5h,
            "active_workers": active_workers,
            "avg_turn_sec": avg_turn_sec,
            "avg_wtok_per_turn": int(round(avg_wtok_per_turn)),
            "est_turns_remaining": est_turns_rem_5h,
        },
        "7d": {
            "burn_pct_per_hour": round(eff_7d_hr_for_pace, 3),
            "burn_pct_per_day": burn_7d_day,
            "sustainable_pct_per_day": sustainable_7d_day,
            "pace_ratio": pace_ratio_7d,
            "peak_pace_ratio": peak_pace_7d,
            "eta_exhaustion_seconds": eta_7d_secs,
            "projected_rem_at_reset_pct": proj_7d_at_reset,
            "will_exhaust_before_reset": will_kill_7d,
            "active_workers": active_workers,
            "avg_turn_sec": avg_turn_sec,
            "avg_wtok_per_turn": int(round(avg_wtok_per_turn)),
            "est_turns_remaining": est_turns_rem_7d,
        },
    }


def collect_antigravity_and_gemini_windows(
    cfg,
    official_quotas=None,
    bq_sync=None,
    force_chat_refresh=False,
    close_signin_if_open=False,
    on_battery=False,
    latest_transcript_mtime=0.0,
):
    now = datetime.now(timezone.utc)
    now_ts = now.timestamp()
    cutoffs = {
        "10m": now - timedelta(minutes=10),
        "30m": now - timedelta(minutes=30),
        "1h": now - timedelta(hours=1),
        "5h": now - timedelta(hours=5),
        "24h": now - timedelta(hours=24),
        "7d": now - timedelta(days=7),
    }

    windows = None
    models_5h = {}
    models_7d = {}
    by_day = {}
    secs_to_rolloff = 0
    secs_to_full_clear = 0
    latest_turn_ts = 0.0
    sparkline_24h = [0] * 24

    # Fast local mtime cache gate: skip re-parsing 8 days of JSONL files if no transcript changed!
    if not force_chat_refresh and os.path.exists(TRANSCRIPT_CACHE_PATH):
        try:
            with open(TRANSCRIPT_CACHE_PATH, "r", encoding="utf-8") as f:
                tc = json.load(f)
            if (
                "latest_turn_ts" in tc
                and "img_weighted_pct" in tc.get("windows", {}).get("24h", {})
                and "active_workers" in tc.get("windows", {}).get("24h", {})
                and latest_transcript_mtime <= float(tc.get("transcript_mtime", 0.0))
                and (now_ts - float(tc.get("polled_at_ts", 0.0))) < (300.0 if on_battery else 120.0)
            ):
                windows = tc["windows"]
                models_5h = tc["models_5h"]
                models_7d = tc["models_7d"]
                by_day = tc["by_day"]
                secs_to_rolloff = int(tc.get("secs_to_rolloff", 0))
                secs_to_full_clear = int(tc.get("secs_to_full_clear", 0))
                latest_turn_ts = float(tc.get("latest_turn_ts", 0.0))
                sparkline_24h = tc.get("sparkline_24h", [0] * 24)
        except Exception:
            windows = None

    if windows is None:
        windows = {
            k: {
                "turns": 0,
                "user_prompts": 0,
                "media_reads": 0,
                "image_turn_equiv": 0,
                "input_tokens": 0,
                "cache_read_tokens": 0,
                "output_tokens": 0,
                "total_tokens": 0,
                "weighted_tokens": 0,
            }
            for k in cutoffs
        }

        model_rx = re.compile(r"setting `Model Selection` from [^\n]+? to ([^\.\n<]+)")
        models_5h = {}
        models_7d = {}
        by_day = {}
        five_hour_turn_timestamps = []
        hourly_buckets_24h = {i: 0 for i in range(24)}
        total_weighted_24h = 0.0
        img_weighted_24h = 0.0
        cache_miss_weighted_24h = 0.0
        cache_miss_count_24h = 0
        large_ctx_turns_24h = 0
        active_workers_15m = set()
        turn_durs_24h = []
        cutoff_15m = now - timedelta(minutes=15)

        pattern = os.path.expanduser("~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl")
        for p in glob.glob(pattern):
            try:
                mtime = os.path.getmtime(p)
                if (now_ts - mtime) > 8 * 86400:
                    continue
            except Exception:
                pass

            try:
                active_imgs_in_conv = 0
                active_img_tok = 0
                pending_m = 0
                prev_ctx = 0
                prev_step_ts = None
                cur_model = "Gemini 4 Argon"
                with open(p, "r", encoding="utf-8", errors="ignore") as f:
                    for line in f:
                        try:
                            d = json.loads(line)
                        except Exception:
                            continue

                        step_type = d.get("type", "")
                        if step_type == "CHECKPOINT":
                            active_imgs_in_conv = 0
                            active_img_tok = 0
                            pending_m = 0
                            prev_ctx = 0

                        content_str = str(d.get("content") or "")
                        if "Model Selection" in content_str and step_type in ("SYSTEM", "USER_INPUT", ""):
                            m_match = model_rx.search(content_str)
                            if m_match:
                                cand_m = m_match.group(1).strip()
                                if "(" not in cand_m or cand_m.endswith(")"):
                                    if "\\" not in cand_m and "[" not in cand_m:
                                        cur_model = cand_m

                        ts_s = d.get("created_at")
                        if not ts_s:
                            continue
                        try:
                            ts = datetime.fromisoformat(ts_s.replace("Z", "+00:00"))
                        except Exception:
                            continue

                        if ts < cutoffs["7d"]:
                            continue

                        is_turn = step_type == "PLANNER_RESPONSE"
                        is_user = step_type == "USER_INPUT" and d.get("source") == "USER_EXPLICIT"
                        media_cnt = len(d.get("media") or [])
                        if media_cnt > 0:
                            active_imgs_in_conv += media_cnt
                            pending_m += media_cnt

                        in_tok = int(d.get("input_tokens") or 0)
                        cache_tok = int(d.get("cache_read_tokens") or 0)
                        out_tok = int(d.get("output_tokens") or 0)
                        tot_tok = in_tok + cache_tok + out_tok

                        upload_img_tok = 0
                        if is_turn and tot_tok > 0:
                            if pending_m > 0:
                                upload_img_tok = min(pending_m * 1290, in_tok)
                                active_img_tok += upload_img_tok
                                pending_m = 0
                            prior_img_tok = max(0, active_img_tok - upload_img_tok)
                            if ts >= cutoffs["24h"]:
                                turn_w = in_tok * 1.0 + cache_tok * 0.1 + out_tok * 4.0
                                total_weighted_24h += turn_w
                                img_re_rate = 1.0 if cache_tok == 0 else 0.1
                                img_re_tok = min(prior_img_tok, cache_tok if cache_tok > 0 else in_tok)
                                img_weighted_24h += upload_img_tok * 1.0 + img_re_tok * img_re_rate
                                if cache_tok == 0 and prev_ctx > 40000:
                                    cache_miss_count_24h += 1
                                    cache_miss_weighted_24h += in_tok * 1.0
                                if (in_tok + cache_tok) > 150000:
                                    large_ctx_turns_24h += 1
                            prev_ctx = in_tok + cache_tok

                        day_k = ts.astimezone().strftime("%Y-%m-%d")
                        bd = by_day.setdefault(
                            day_k,
                            {
                                "date": day_k,
                                "turns": 0,
                                "user_prompts": 0,
                                "media_reads": 0,
                                "image_turn_equiv": 0,
                                "total_tokens": 0,
                                "api_spend_usd": 0.0,
                            },
                        )
                        if is_turn:
                            bd["turns"] += 1
                            bd["image_turn_equiv"] += active_imgs_in_conv
                            bd["total_tokens"] += tot_tok

                            m7 = models_7d.setdefault(
                                cur_model,
                                {"model": cur_model, "turns": 0, "input_tokens": 0, "output_tokens": 0, "total_tokens": 0},
                            )
                            m7["turns"] += 1
                            m7["input_tokens"] += in_tok + cache_tok
                            m7["output_tokens"] += out_tok
                            m7["total_tokens"] += tot_tok

                        if is_user:
                            bd["user_prompts"] += 1
                        bd["media_reads"] += media_cnt

                        age_hours = int((now - ts).total_seconds() // 3600)
                        if is_turn and 0 <= age_hours < 24:
                            hourly_buckets_24h[age_hours] = hourly_buckets_24h.get(age_hours, 0) + 1

                        wtok_turn = int(round(in_tok + 0.1 * cache_tok + 4.0 * out_tok)) if is_turn else 0
                        ts_epoch = ts.timestamp()
                        if is_turn and ts >= cutoffs["24h"]:
                            if prev_step_ts is not None:
                                dt_s = ts_epoch - prev_step_ts
                                if 0.5 <= dt_s <= 300.0:
                                    turn_durs_24h.append(dt_s)
                            if ts >= cutoff_15m:
                                active_workers_15m.add(p)
                        prev_step_ts = ts_epoch

                        for k, cutoff in cutoffs.items():
                            if ts >= cutoff:
                                if is_turn:
                                    windows[k]["turns"] += 1
                                    windows[k]["image_turn_equiv"] += active_imgs_in_conv
                                    windows[k]["input_tokens"] += in_tok
                                    windows[k]["cache_read_tokens"] += cache_tok
                                    windows[k]["output_tokens"] += out_tok
                                    windows[k]["total_tokens"] += tot_tok
                                    windows[k]["weighted_tokens"] += wtok_turn
                                if is_user:
                                    windows[k]["user_prompts"] += 1
                                windows[k]["media_reads"] += media_cnt

                        if is_turn and ts >= cutoffs["5h"]:
                            five_hour_turn_timestamps.append(ts)
                            m5 = models_5h.setdefault(
                                cur_model,
                                {"model": cur_model, "turns": 0, "input_tokens": 0, "output_tokens": 0, "total_tokens": 0},
                            )
                            m5["turns"] += 1
                            m5["input_tokens"] += in_tok + cache_tok
                            m5["output_tokens"] += out_tok
                            m5["total_tokens"] += tot_tok
            except Exception:
                pass

        five_hour_turn_timestamps.sort()
        if five_hour_turn_timestamps:
            oldest_5h = five_hour_turn_timestamps[0]
            secs_to_rolloff = max(0, int(((oldest_5h + timedelta(hours=5)) - now).total_seconds()))
            latest_5h = five_hour_turn_timestamps[-1]
            latest_turn_ts = latest_5h.timestamp()
            secs_to_full_clear = max(0, int(((latest_5h + timedelta(hours=5)) - now).total_seconds()))
        else:
            secs_to_rolloff = 0
            secs_to_full_clear = 0
            latest_turn_ts = 0.0

        sparkline_24h = [hourly_buckets_24h[i] for i in range(23, -1, -1)]
        w24_turns = max(1, windows["24h"]["turns"])
        if total_weighted_24h > 0:
            windows["24h"]["img_weighted_pct"] = round(100.0 * img_weighted_24h / total_weighted_24h, 1)
            windows["24h"]["cache_miss_weighted_pct"] = round(100.0 * cache_miss_weighted_24h / total_weighted_24h, 1)
        else:
            windows["24h"]["img_weighted_pct"] = 0.0
            windows["24h"]["cache_miss_weighted_pct"] = 0.0
        windows["24h"]["cache_miss_count"] = cache_miss_count_24h
        windows["24h"]["large_ctx_pct"] = round(100.0 * large_ctx_turns_24h / w24_turns, 1)
        windows["24h"]["active_workers"] = len(active_workers_15m)
        windows["24h"]["avg_turn_sec"] = round(sum(turn_durs_24h) / len(turn_durs_24h), 1) if turn_durs_24h else 0.0
        windows["24h"]["avg_wtok_per_turn"] = int(round(windows["24h"]["weighted_tokens"] / w24_turns)) if windows["24h"]["turns"] > 0 else 0
        try:
            with open(TRANSCRIPT_CACHE_PATH, "w", encoding="utf-8") as f:
                json.dump(
                    {
                        "polled_at_ts": now_ts,
                        "transcript_mtime": latest_transcript_mtime,
                        "windows": windows,
                        "models_5h": models_5h,
                        "models_7d": models_7d,
                        "by_day": by_day,
                        "secs_to_rolloff": secs_to_rolloff,
                        "secs_to_full_clear": secs_to_full_clear,
                        "latest_turn_ts": round(latest_turn_ts, 1),
                        "sparkline_24h": sparkline_24h,
                    },
                    f,
                )
        except Exception:
            pass

    for bd in by_day.values():
        bd["api_spend_usd"] = 0.0
    if bq_sync and bq_sync.get("live_monitoring_calls"):
        for mc in bq_sync["live_monitoring_calls"]:
            day_k = str(mc.get("local", ""))[:10]
            if day_k and day_k in by_day:
                by_day[day_k]["api_spend_usd"] = round(
                    by_day[day_k]["api_spend_usd"] + float(mc.get("cost_usd", 0.0)), 4
                )

    used_5h = windows["5h"]["turns"]
    used_7d = windows["7d"]["turns"]

    # Prefer Official Server-Side Quota Summary (`retrieveUserQuotaSummary`) when available!
    q_gem_5h = (official_quotas or {}).get("gemini-5h")
    q_gem_7d = (official_quotas or {}).get("gemini-weekly")

    if q_gem_5h:
        pct_rem_5h = q_gem_5h["remaining_pct"]
        pct_used_5h = q_gem_5h["used_pct"]
        reset_5h_secs = q_gem_5h["reset_seconds"]
        reset_5h_iso = q_gem_5h["reset_time_iso"]
        source_5h = "official_api"
        # Estimate implied turn capacity from current burn if used_pct > 2%
        budget_5h = int(round(used_5h / (pct_used_5h / 100.0))) if pct_used_5h >= 2.0 and used_5h > 0 else int(cfg.get("five_hour_turn_budget", 800))
        rem_5h = max(0, budget_5h - used_5h)
    else:
        budget_5h = max(1, int(cfg.get("five_hour_turn_budget", 800)))
        rem_5h = max(0, budget_5h - used_5h)
        pct_used_5h = min(100.0, round((used_5h / budget_5h) * 100.0, 1))
        pct_rem_5h = max(0.0, round(100.0 - pct_used_5h, 1))
        reset_5h_secs = secs_to_full_clear
        reset_5h_iso = ""
        source_5h = "local_transcript_est"

    if q_gem_7d:
        pct_rem_7d = q_gem_7d["remaining_pct"]
        pct_used_7d = q_gem_7d["used_pct"]
        reset_7d_secs = q_gem_7d["reset_seconds"]
        reset_7d_iso = q_gem_7d["reset_time_iso"]
        source_7d = "official_api"
        budget_7d = int(round(used_7d / (pct_used_7d / 100.0))) if pct_used_7d >= 2.0 and used_7d > 0 else int(cfg.get("weekly_turn_budget", 15000))
        rem_7d = max(0, budget_7d - used_7d)
    else:
        budget_7d = max(1, int(cfg.get("weekly_turn_budget", 15000)))
        rem_7d = max(0, budget_7d - used_7d)
        pct_used_7d = min(100.0, round((used_7d / budget_7d) * 100.0, 1))
        pct_rem_7d = max(0.0, round(100.0 - pct_used_7d, 1))
        reset_7d_secs = 0
        reset_7d_iso = ""
        source_7d = "local_transcript_est"

    vel = _record_and_calc_velocity(
        now.timestamp(),
        pct_rem_5h,
        pct_rem_7d,
        reset_5h_secs,
        reset_7d_secs,
        windows,
        vu_decay_minutes=int(cfg.get("vu_peak_decay_minutes", 60)),
        latest_turn_ts=latest_turn_ts,
    )
    gemini_chat_gauge = poll_gemini_chat_usage(
        cfg,
        force_refresh=force_chat_refresh,
        close_signin_if_open=close_signin_if_open,
        on_battery=on_battery,
    )

    return {
        "quota_source": source_5h,
        "windows": windows,
        "five_hour_gauge": {
            "used_turns": used_5h,
            "budget_turns": budget_5h,
            "remaining_turns": rem_5h,
            "used_pct": pct_used_5h,
            "remaining_pct": pct_rem_5h,
            "user_prompts": windows["5h"]["user_prompts"],
            "media_reads": windows["5h"]["media_reads"],
            "image_turn_equiv": windows["5h"]["image_turn_equiv"],
            "total_tokens": windows["5h"]["total_tokens"],
            "next_turn_rolloff_seconds": reset_5h_secs if q_gem_5h else secs_to_rolloff,
            "full_window_reset_seconds": reset_5h_secs,
            "reset_time_iso": reset_5h_iso,
            "burn_pct_per_hour": vel["5h"]["burn_pct_per_hour"],
            "sustainable_pct_per_hour": vel["5h"]["sustainable_pct_per_hour"],
            "pace_ratio": vel["5h"]["pace_ratio"],
            "peak_pace_ratio": vel["5h"]["peak_pace_ratio"],
            "eta_exhaustion_seconds": vel["5h"]["eta_exhaustion_seconds"],
            "projected_rem_at_reset_pct": vel["5h"]["projected_rem_at_reset_pct"],
            "will_exhaust_before_reset": vel["5h"]["will_exhaust_before_reset"],
            "active_workers": vel["5h"]["active_workers"],
            "avg_turn_sec": vel["5h"]["avg_turn_sec"],
            "avg_wtok_per_turn": vel["5h"]["avg_wtok_per_turn"],
            "est_turns_remaining": vel["5h"]["est_turns_remaining"],
        },
        "weekly_gauge": {
            "used_turns": used_7d,
            "budget_turns": budget_7d,
            "remaining_turns": rem_7d,
            "used_pct": pct_used_7d,
            "remaining_pct": pct_rem_7d,
            "user_prompts": windows["7d"]["user_prompts"],
            "media_reads": windows["7d"]["media_reads"],
            "image_turn_equiv": windows["7d"]["image_turn_equiv"],
            "total_tokens": windows["7d"]["total_tokens"],
            "reset_seconds": reset_7d_secs,
            "reset_time_iso": reset_7d_iso,
            "burn_pct_per_hour": vel["7d"]["burn_pct_per_hour"],
            "burn_pct_per_day": vel["7d"]["burn_pct_per_day"],
            "sustainable_pct_per_day": vel["7d"]["sustainable_pct_per_day"],
            "pace_ratio": vel["7d"]["pace_ratio"],
            "peak_pace_ratio": vel["7d"]["peak_pace_ratio"],
            "eta_exhaustion_seconds": vel["7d"]["eta_exhaustion_seconds"],
            "projected_rem_at_reset_pct": vel["7d"]["projected_rem_at_reset_pct"],
            "will_exhaust_before_reset": vel["7d"]["will_exhaust_before_reset"],
            "active_workers": vel["7d"]["active_workers"],
            "avg_turn_sec": vel["7d"]["avg_turn_sec"],
            "avg_wtok_per_turn": vel["7d"]["avg_wtok_per_turn"],
            "est_turns_remaining": vel["7d"]["est_turns_remaining"],
        },
        "gemini_web_gauge": gemini_chat_gauge,
        "models_5h": sorted(models_5h.values(), key=lambda x: x["turns"], reverse=True),
        "models_7d": sorted(models_7d.values(), key=lambda x: x["turns"], reverse=True),
        "by_day": [by_day[k] for k in sorted(by_day.keys())],
        "sparkline_24h": sparkline_24h,
    }


def _get_latest_claude_transcript_mtime():
    """Fast local filesystem mtime check across ~/.claude/projects/**/*.jsonl transcripts."""
    pattern = os.path.expanduser("~/.claude/projects/**/*.jsonl")
    latest = 0.0
    for p in glob.glob(pattern, recursive=True):
        try:
            mt = os.path.getmtime(p)
            if mt > latest:
                latest = mt
        except Exception:
            pass
    return round(latest, 3)


def _read_claude_keychain_oauth():
    try:
        res = subprocess.run(
            ["/usr/bin/security", "find-generic-password", "-s", "Claude Code-credentials", "-w"],
            capture_output=True,
            text=True,
            timeout=2.0,
        )
        if res.returncode == 0 and res.stdout.strip():
            creds = json.loads(res.stdout.strip())
            return creds.get("claudeAiOauth") or {}
    except Exception:
        pass
    return {}


def _refresh_claude_cli_auth():
    for candidate in (
        os.path.expanduser("~/.local/bin/claude"),
        "/opt/homebrew/bin/claude",
        "/usr/local/bin/claude",
    ):
        if os.path.exists(candidate):
            try:
                subprocess.run([candidate, "auth", "status"], capture_output=True, text=True, timeout=6.0)
                return
            except Exception:
                pass


def open_claude_cli_login():
    for candidate in (
        os.path.expanduser("~/.local/bin/claude"),
        "/opt/homebrew/bin/claude",
        "/usr/local/bin/claude",
    ):
        if os.path.exists(candidate):
            try:
                subprocess.Popen(
                    [candidate, "auth", "login"],
                    stdin=subprocess.DEVNULL,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    start_new_session=True,
                )
                return True
            except Exception:
                pass
    return False


def poll_official_claude_quotas(force=False, on_battery=False, latest_claude_mtime=0.0):
    """
    Polls official Anthropic Claude OAuth usage (`https://api.anthropic.com/api/oauth/usage`)
    with smart event-driven mtime gating and 45m stale-cache expiration:
      - Polls every 120s AC / 600s Battery when `~/.claude` is idle (catches Claude Desktop / web usage too).
      - Never serves stale cached buckets older than 45 minutes; preserves weekly reset schedule anchor
        and reports `auth_expired=True` when standalone Claude CLI 30-day OAuth needs re-login.
    """
    now = datetime.now(timezone.utc)
    now_ts = now.timestamp()
    idle_ttl = 600.0 if on_battery else 120.0
    max_stale_sec = 2700.0

    cached_buckets = None
    cached_sub = "claude"
    weekly_reset_anchor_iso = ""
    if os.path.exists(CLAUDE_QUOTA_CACHE_PATH):
        try:
            with open(CLAUDE_QUOTA_CACHE_PATH, "r", encoding="utf-8") as f:
                c = json.load(f)
            c_ts = float(c.get("polled_at_ts", 0.0))
            c_mt = float(c.get("transcript_mtime", 0.0))
            cached_sub = c.get("subscription_type", "claude")
            c_buckets = c.get("buckets") or {}
            wk_iso = str((c_buckets.get("claude-weekly") or {}).get("reset_time_iso") or "")
            if wk_iso:
                try:
                    wk_dt = datetime.fromisoformat(wk_iso.replace("Z", "+00:00"))
                    while wk_dt <= now:
                        wk_dt = wk_dt + timedelta(days=7)
                    weekly_reset_anchor_iso = wk_dt.isoformat()
                except Exception:
                    weekly_reset_anchor_iso = ""
            if c_buckets and (now_ts - c_ts) < max_stale_sec:
                cached_buckets = _recompute_quota_reset_seconds(c_buckets, now)
                if not force:
                    if (now_ts - c_ts) < 20.0:
                        return cached_buckets, cached_sub, False, weekly_reset_anchor_iso
                    if latest_claude_mtime <= c_mt and (now_ts - c_ts) < idle_ttl:
                        return cached_buckets, cached_sub, False, weekly_reset_anchor_iso
        except Exception:
            pass

    oauth = _read_claude_keychain_oauth()
    if not oauth:
        return cached_buckets, cached_sub, True, weekly_reset_anchor_iso

    now_ms = int(now_ts * 1000)
    raw_exp = int(oauth.get("expiresAt") or 0)
    exp_ms = raw_exp * 1000 if (0 < raw_exp < 10_000_000_000) else raw_exp
    if not oauth.get("accessToken") or (exp_ms and now_ms >= (exp_ms - 60000)):
        _refresh_claude_cli_auth()
        oauth = _read_claude_keychain_oauth()

    tok = oauth.get("accessToken")
    sub_type = str(oauth.get("subscriptionType") or cached_sub)
    if not tok:
        return cached_buckets, sub_type, True, weekly_reset_anchor_iso

    raw = None
    auth_failed = False
    for attempt in range(2):
        try:
            req = urllib.request.Request(
                CLAUDE_USAGE_URL,
                headers={
                    "Authorization": f"Bearer {tok}",
                    "anthropic-beta": "oauth-2025-04-20",
                    "User-Agent": "claude-code/2.1.330",
                    "Accept": "application/json",
                },
            )
            with urllib.request.urlopen(req, timeout=8) as resp:
                raw = json.loads(resp.read().decode("utf-8"))
            auth_failed = False
            break
        except urllib.error.HTTPError as he:
            if he.code == 401 and attempt == 0:
                auth_failed = True
                _refresh_claude_cli_auth()
                oauth = _read_claude_keychain_oauth()
                tok = oauth.get("accessToken")
                if not tok:
                    break
            else:
                if he.code in (401, 403):
                    auth_failed = True
                break
        except Exception:
            break

    if not raw:
        return cached_buckets, sub_type, auth_failed, weekly_reset_anchor_iso

    parsed = {}
    for key_out, raw_key in (("claude-5h", "five_hour"), ("claude-weekly", "seven_day")):
        blk = raw.get(raw_key) or {}
        used_pct = round(max(0.0, min(100.0, float(blk.get("utilization") or 0.0))), 1)
        rem_pct = round(max(0.0, 100.0 - used_pct), 1)
        rt_str = str(blk.get("resets_at") or "")
        reset_secs = 0
        if rt_str:
            try:
                rt_dt = datetime.fromisoformat(rt_str.replace("Z", "+00:00"))
                reset_secs = max(0, int((rt_dt - now).total_seconds()))
            except Exception:
                reset_secs = 0
        parsed[key_out] = {
            "bucket_id": key_out,
            "used_pct": used_pct,
            "remaining_pct": rem_pct,
            "reset_time_iso": rt_str,
            "reset_seconds": reset_secs,
        }

    try:
        with open(CLAUDE_QUOTA_CACHE_PATH, "w", encoding="utf-8") as f:
            json.dump(
                {
                    "polled_at_ts": now_ts,
                    "transcript_mtime": latest_claude_mtime,
                    "subscription_type": sub_type,
                    "buckets": parsed,
                },
                f,
            )
    except Exception:
        pass

    return parsed, sub_type, False, str((parsed.get("claude-weekly") or {}).get("reset_time_iso") or weekly_reset_anchor_iso)


def collect_claude_usage(cfg, force_refresh=False, on_battery=False):
    """
    Collects official Anthropic 5h & Weekly usage limits + local `~/.claude/projects/**/*.jsonl`
    assistant turn/token velocity to drive identical 360°/270° & Classic gauges for Claude.
    """
    now = datetime.now(timezone.utc)
    now_ts = now.timestamp()
    latest_claude_mtime = _get_latest_claude_transcript_mtime()
    claude_quotas, sub_type, auth_expired, wk_reset_anchor_iso = poll_official_claude_quotas(
        force=force_refresh, on_battery=on_battery, latest_claude_mtime=latest_claude_mtime
    )
    wk_cycle_start = now - timedelta(days=7)
    wk_anchor_secs = 0
    if wk_reset_anchor_iso:
        try:
            wk_anchor_dt = datetime.fromisoformat(wk_reset_anchor_iso.replace("Z", "+00:00"))
            wk_anchor_secs = max(0, int((wk_anchor_dt - now).total_seconds()))
            wk_cycle_start = wk_anchor_dt - timedelta(days=7)
        except Exception:
            pass

    cutoffs = {
        "10m": now - timedelta(minutes=10),
        "30m": now - timedelta(minutes=30),
        "1h": now - timedelta(hours=1),
        "5h": now - timedelta(hours=5),
        "24h": now - timedelta(hours=24),
        "7d": now - timedelta(days=7),
    }

    windows = None
    secs_to_rolloff = 0
    secs_to_full_clear = 0
    latest_turn_ts = 0.0

    if not force_refresh and os.path.exists(CLAUDE_TRANSCRIPT_CACHE_PATH):
        try:
            with open(CLAUDE_TRANSCRIPT_CACHE_PATH, "r", encoding="utf-8") as f:
                tc = json.load(f)
            if (
                "latest_turn_ts" in tc
                and "active_workers" in tc.get("windows", {}).get("24h", {})
                and tc.get("wk_reset_anchor_iso") == wk_reset_anchor_iso
                and latest_claude_mtime <= float(tc.get("transcript_mtime", 0.0))
                and (now_ts - float(tc.get("polled_at_ts", 0.0))) < (300.0 if on_battery else 120.0)
            ):
                windows = tc["windows"]
                secs_to_rolloff = int(tc.get("secs_to_rolloff", 0))
                secs_to_full_clear = int(tc.get("secs_to_full_clear", 0))
                latest_turn_ts = float(tc.get("latest_turn_ts", 0.0))
        except Exception:
            windows = None

    if windows is None:
        windows = {
            k: {
                "turns": 0,
                "user_prompts": 0,
                "media_reads": 0,
                "image_turn_equiv": 0,
                "input_tokens": 0,
                "cache_read_tokens": 0,
                "output_tokens": 0,
                "total_tokens": 0,
                "weighted_tokens": 0,
            }
            for k in cutoffs
        }
        five_hour_turn_timestamps = []
        active_workers_15m = set()
        turn_durs_24h = []
        wtok_since_wk_reset = 0
        turns_since_wk_reset = 0
        cutoff_15m = now - timedelta(minutes=15)
        pattern = os.path.expanduser("~/.claude/projects/**/*.jsonl")
        for p in glob.glob(pattern, recursive=True):
            try:
                if (now_ts - os.path.getmtime(p)) > 8 * 86400:
                    continue
            except Exception:
                pass

            try:
                prev_step_ts = None
                with open(p, "r", encoding="utf-8", errors="ignore") as f:
                    for line in f:
                        try:
                            d = json.loads(line)
                        except Exception:
                            continue
                        ts_s = d.get("timestamp")
                        if not ts_s:
                            continue
                        try:
                            ts = datetime.fromisoformat(str(ts_s).replace("Z", "+00:00"))
                        except Exception:
                            continue
                        if ts < cutoffs["7d"]:
                            continue

                        s_type = d.get("type", "")
                        is_turn = s_type == "assistant"
                        is_user = s_type == "user"
                        if not is_turn and not is_user:
                            continue

                        in_tok = 0
                        cache_tok = 0
                        out_tok = 0
                        if is_turn:
                            usage = (d.get("message") or {}).get("usage") or {}
                            in_tok = int(usage.get("input_tokens") or 0) + int(
                                usage.get("cache_creation_input_tokens") or 0
                            )
                            cache_tok = int(usage.get("cache_read_input_tokens") or 0)
                            out_tok = int(usage.get("output_tokens") or 0)
                        tot_tok = in_tok + cache_tok + out_tok
                        wtok_turn = int(round(in_tok + 0.1 * cache_tok + 4.0 * out_tok)) if is_turn else 0
                        ts_epoch = ts.timestamp()
                        if is_turn and ts >= cutoffs["24h"]:
                            if prev_step_ts is not None:
                                dt_s = ts_epoch - prev_step_ts
                                if 0.5 <= dt_s <= 300.0:
                                    turn_durs_24h.append(dt_s)
                            if ts >= cutoff_15m:
                                active_workers_15m.add(p)
                        prev_step_ts = ts_epoch

                        for k, cutoff in cutoffs.items():
                            if ts >= cutoff:
                                if is_turn:
                                    windows[k]["turns"] += 1
                                    windows[k]["input_tokens"] += in_tok
                                    windows[k]["cache_read_tokens"] += cache_tok
                                    windows[k]["output_tokens"] += out_tok
                                    windows[k]["total_tokens"] += tot_tok
                                    windows[k]["weighted_tokens"] += wtok_turn
                                elif is_user:
                                    windows[k]["user_prompts"] += 1

                        if is_turn and ts >= wk_cycle_start:
                            wtok_since_wk_reset += wtok_turn
                            turns_since_wk_reset += 1
                        if is_turn and ts >= cutoffs["5h"]:
                            five_hour_turn_timestamps.append(ts)
            except Exception:
                pass

        five_hour_turn_timestamps.sort()
        if five_hour_turn_timestamps:
            oldest_5h = five_hour_turn_timestamps[0]
            secs_to_rolloff = max(0, int(((oldest_5h + timedelta(hours=5)) - now).total_seconds()))
            latest_5h = five_hour_turn_timestamps[-1]
            latest_turn_ts = latest_5h.timestamp()
            secs_to_full_clear = max(0, int(((latest_5h + timedelta(hours=5)) - now).total_seconds()))

        w24_cld_turns = max(1, windows["24h"]["turns"])
        windows["24h"]["active_workers"] = len(active_workers_15m)
        windows["24h"]["avg_turn_sec"] = round(sum(turn_durs_24h) / len(turn_durs_24h), 1) if turn_durs_24h else 0.0
        windows["24h"]["avg_wtok_per_turn"] = int(round(windows["24h"]["weighted_tokens"] / w24_cld_turns)) if windows["24h"]["turns"] > 0 else 0
        windows["7d"]["wtok_wk_cycle"] = wtok_since_wk_reset
        windows["7d"]["turns_wk_cycle"] = turns_since_wk_reset

        try:
            with open(CLAUDE_TRANSCRIPT_CACHE_PATH, "w", encoding="utf-8") as f:
                json.dump(
                    {
                        "polled_at_ts": now_ts,
                        "transcript_mtime": latest_claude_mtime,
                        "wk_reset_anchor_iso": wk_reset_anchor_iso,
                        "windows": windows,
                        "secs_to_rolloff": secs_to_rolloff,
                        "secs_to_full_clear": secs_to_full_clear,
                        "latest_turn_ts": round(latest_turn_ts, 1),
                    },
                    f,
                )
        except Exception:
            pass

    used_5h = windows["5h"]["turns"]
    used_7d = windows["7d"]["turns"]
    q_5h = (claude_quotas or {}).get("claude-5h")
    q_7d = (claude_quotas or {}).get("claude-weekly")

    if q_5h:
        pct_rem_5h = q_5h["remaining_pct"]
        pct_used_5h = q_5h["used_pct"]
        reset_5h_secs = q_5h["reset_seconds"]
        reset_5h_iso = q_5h["reset_time_iso"]
        source_5h = "anthropic_oauth_api"
        budget_5h = int(round(used_5h / (pct_used_5h / 100.0))) if pct_used_5h >= 2.0 and used_5h > 0 else 150
        rem_5h = max(0, budget_5h - used_5h)
    else:
        wtok_5h_est = float(windows["5h"].get("weighted_tokens") or 0.0)
        wtok_5h_cap = 50_000_000.0 if str(sub_type).lower() in ("team", "max") else 18_000_000.0
        pct_used_5h = min(100.0, round((wtok_5h_est / wtok_5h_cap) * 100.0, 1)) if wtok_5h_est > 0 else 0.0
        pct_rem_5h = max(0.0, round(100.0 - pct_used_5h, 1))
        budget_5h = int(round(used_5h / (pct_used_5h / 100.0))) if pct_used_5h >= 1.0 and used_5h > 0 else 1500
        rem_5h = max(0, budget_5h - used_5h)
        reset_5h_secs = secs_to_rolloff if secs_to_rolloff > 0 else secs_to_full_clear
        reset_5h_iso = ""
        source_5h = "oauth_expired_est" if auth_expired else "local_claude_est"

    if q_7d:
        pct_rem_7d = q_7d["remaining_pct"]
        pct_used_7d = q_7d["used_pct"]
        reset_7d_secs = q_7d["reset_seconds"]
        reset_7d_iso = q_7d["reset_time_iso"]
        budget_7d = int(round(used_7d / (pct_used_7d / 100.0))) if pct_used_7d >= 2.0 and used_7d > 0 else 1500
        rem_7d = max(0, budget_7d - used_7d)
    else:
        wtok_wk_est = float(windows["7d"].get("wtok_wk_cycle") or windows["24h"].get("weighted_tokens") or 0.0)
        used_wk_turns = int(windows["7d"].get("turns_wk_cycle") or used_7d)
        wtok_7d_cap = 225_000_000.0 if str(sub_type).lower() in ("team", "max") else 80_000_000.0
        pct_used_7d = min(100.0, round((wtok_wk_est / wtok_7d_cap) * 100.0, 1)) if wtok_wk_est > 0 else 0.0
        pct_rem_7d = max(0.0, round(100.0 - pct_used_7d, 1))
        budget_7d = int(round(used_wk_turns / (pct_used_7d / 100.0))) if pct_used_7d >= 1.0 and used_wk_turns > 0 else 7000
        rem_7d = max(0, budget_7d - used_wk_turns)
        reset_7d_secs = wk_anchor_secs
        reset_7d_iso = wk_reset_anchor_iso

    vel = _record_and_calc_velocity(
        now_ts,
        pct_rem_5h,
        pct_rem_7d,
        reset_5h_secs,
        reset_7d_secs,
        windows,
        vu_decay_minutes=int(cfg.get("vu_peak_decay_minutes", 60)),
        latest_turn_ts=latest_turn_ts,
        history_path=CLAUDE_QUOTA_HISTORY_PATH,
        vu_prefix="claude",
    )

    return {
        "quota_source": source_5h,
        "subscription_type": sub_type,
        "auth_expired": bool(auth_expired),
        "five_hour_gauge": {
            "used_turns": used_5h,
            "budget_turns": budget_5h,
            "remaining_turns": rem_5h,
            "used_pct": pct_used_5h,
            "remaining_pct": pct_rem_5h,
            "user_prompts": windows["5h"]["user_prompts"],
            "media_reads": 0,
            "image_turn_equiv": 0,
            "total_tokens": windows["5h"]["total_tokens"],
            "next_turn_rolloff_seconds": reset_5h_secs if q_5h else secs_to_rolloff,
            "full_window_reset_seconds": reset_5h_secs,
            "reset_time_iso": reset_5h_iso,
            "burn_pct_per_hour": vel["5h"]["burn_pct_per_hour"],
            "sustainable_pct_per_hour": vel["5h"]["sustainable_pct_per_hour"],
            "pace_ratio": vel["5h"]["pace_ratio"],
            "peak_pace_ratio": vel["5h"]["peak_pace_ratio"],
            "eta_exhaustion_seconds": vel["5h"]["eta_exhaustion_seconds"],
            "projected_rem_at_reset_pct": vel["5h"]["projected_rem_at_reset_pct"],
            "will_exhaust_before_reset": vel["5h"]["will_exhaust_before_reset"],
            "active_workers": vel["5h"]["active_workers"],
            "avg_turn_sec": vel["5h"]["avg_turn_sec"],
            "avg_wtok_per_turn": vel["5h"]["avg_wtok_per_turn"],
            "est_turns_remaining": vel["5h"]["est_turns_remaining"],
        },
        "weekly_gauge": {
            "used_turns": used_7d,
            "budget_turns": budget_7d,
            "remaining_turns": rem_7d,
            "used_pct": pct_used_7d,
            "remaining_pct": pct_rem_7d,
            "user_prompts": windows["7d"]["user_prompts"],
            "media_reads": 0,
            "image_turn_equiv": 0,
            "total_tokens": windows["7d"]["total_tokens"],
            "reset_seconds": reset_7d_secs,
            "reset_time_iso": reset_7d_iso,
            "burn_pct_per_hour": vel["7d"]["burn_pct_per_hour"],
            "burn_pct_per_day": vel["7d"]["burn_pct_per_day"],
            "sustainable_pct_per_day": vel["7d"]["sustainable_pct_per_day"],
            "pace_ratio": vel["7d"]["pace_ratio"],
            "peak_pace_ratio": vel["7d"]["peak_pace_ratio"],
            "eta_exhaustion_seconds": vel["7d"]["eta_exhaustion_seconds"],
            "projected_rem_at_reset_pct": vel["7d"]["projected_rem_at_reset_pct"],
            "will_exhaust_before_reset": vel["7d"]["will_exhaust_before_reset"],
            "active_workers": vel["7d"]["active_workers"],
            "avg_turn_sec": vel["7d"]["avg_turn_sec"],
            "avg_wtok_per_turn": vel["7d"]["avg_wtok_per_turn"],
            "est_turns_remaining": vel["7d"]["est_turns_remaining"],
        },
    }


def collect_claude_preview(official_quotas=None):
    claude_dir = os.path.expanduser("~/.claude")
    has_claude = os.path.isdir(claude_dir)
    sessions_dir = os.path.join(claude_dir, "sessions")
    session_count = len(glob.glob(os.path.join(sessions_dir, "*"))) if os.path.isdir(sessions_dir) else 0
    q_3p_5h = (official_quotas or {}).get("3p-5h")
    q_3p_7d = (official_quotas or {}).get("3p-weekly")
    return {
        "installed": has_claude,
        "status": "AGY 3P Live + Local ~/.claude Ready",
        "local_sessions_detected": session_count,
        "agy_3p_5h_remaining_pct": q_3p_5h["remaining_pct"] if q_3p_5h else 100.0,
        "agy_3p_weekly_remaining_pct": q_3p_7d["remaining_pct"] if q_3p_7d else 100.0,
        "agy_3p_5h_reset_seconds": q_3p_5h["reset_seconds"] if q_3p_5h else 0,
        "agy_3p_weekly_reset_seconds": q_3p_7d["reset_seconds"] if q_3p_7d else 0,
    }


def build_full_telemetry(force_cloud=False, force_chat=False):
    cfg = load_widget_config()
    ledger = load_credit_ledger()
    on_battery = _is_on_battery_power()
    latest_mtime = _get_latest_transcript_mtime()
    official_quotas = poll_official_antigravity_quotas(
        force=force_cloud, on_battery=on_battery, latest_transcript_mtime=latest_mtime
    )
    cloud_data = poll_cloud_and_bq(
        ledger,
        force_cloud=force_cloud,
        ttl_sec=int(cfg.get("cloud_sync_ttl_seconds", 300)) * (2 if on_battery else 1),
    )
    bq_sync = cloud_data.get("bq_sync", {})

    ledger = load_credit_ledger()
    gdp = ledger.get("pools", {}).get("gdp_cloud_ai_studio_credits", {})
    flow = ledger.get("pools", {}).get("google_flow_creative_web_credits", {})
    grants = gdp.get("grants", [])
    for g in grants:
        if "FreeTrial" in g.get("credit_id", "") and "settled_remaining_usd" in g:
            # Google Cloud $300 Free Trial does not apply to Gemini/AI Studio calls;
            # keep its balance pinned to actual settled FreeTrial deductions in BigQuery.
            g["remaining_usd"] = round(float(g["settled_remaining_usd"]), 4)

    total_live_usd = round(sum(float(g.get("remaining_usd", 0.0)) for g in grants), 2)
    total_settled_usd = round(
        sum(float(g.get("settled_remaining_usd", g.get("remaining_usd", 0.0))) for g in grants), 2
    )
    total_initial_usd = round(sum(float(g.get("initial_usd", 0.0)) for g in grants), 2)

    today_dt = datetime.now()
    ft_exp = datetime(2027, 1, 20)
    days_to_ft_exp = max(1, (ft_exp - today_dt).days)
    target_daily_all = round(total_live_usd / days_to_ft_exp, 2)

    gdp_grants = [g for g in grants if "CREDIT_TYPE_MONTHLY" in g.get("credit_id", "")]
    active_gdp_grants = [g for g in gdp_grants if float(g.get("remaining_usd", 0.0)) > 0.0]
    gdp_rem = round(sum(float(g.get("remaining_usd", 0.0)) for g in gdp_grants), 2)
    gdp_init = round(
        sum(float(g.get("initial_usd", 0.0)) for g in (active_gdp_grants or gdp_grants[-1:])), 2
    ) if gdp_grants else 0.0
    if today_dt.day < 21:
        next_gdp_dt = datetime(today_dt.year, today_dt.month, 21)
    else:
        nxt_y = today_dt.year + (1 if today_dt.month == 12 else 0)
        nxt_m = 1 if today_dt.month == 12 else today_dt.month + 1
        next_gdp_dt = datetime(nxt_y, nxt_m, 21)
    days_to_next_gdp = max(1, (next_gdp_dt - today_dt).days)
    target_daily_gdp = round(gdp_rem / days_to_next_gdp, 2)

    free_trial_grant = next((g for g in grants if "FreeTrial" in g.get("credit_id", "")), None)
    ft_rem = (
        round(float(free_trial_grant.get("settled_remaining_usd", free_trial_grant["remaining_usd"])), 2)
        if free_trial_grant
        else 0.0
    )
    ft_init = round(float(free_trial_grant["initial_usd"]), 2) if free_trial_grant else 0.0

    prepay_info = _compute_prepay_wallet(gdp, bq_sync, grants)
    prepay_rem = prepay_info["remaining_usd"]
    ai_studio_total_rem = round(gdp_rem + prepay_rem, 2)
    total_live_usd = round(ai_studio_total_rem + ft_rem, 2)

    agy_usage = collect_antigravity_and_gemini_windows(
        cfg,
        official_quotas=official_quotas,
        bq_sync=bq_sync,
        force_chat_refresh=bool(force_chat or (force_cloud and cfg.get("hud_show_gemini_chat", False))),
        close_signin_if_open=bool(force_chat),
        on_battery=on_battery,
        latest_transcript_mtime=latest_mtime,
    )
    claude_usage = collect_claude_usage(cfg, force_refresh=force_cloud, on_battery=on_battery)

    w24 = agy_usage["windows"]["24h"]
    w24_imgs = int(w24.get("media_reads", 0))
    img_pct = float(w24.get("img_weighted_pct", 0.0))
    miss_pct = float(w24.get("cache_miss_weighted_pct", 0.0))
    miss_cnt = int(w24.get("cache_miss_count", 0))
    large_pct = float(w24.get("large_ctx_pct", 0.0))
    arbitrage_alert = None
    if miss_pct >= 12.0 or img_pct >= 8.0 or large_pct >= 50.0:
        arbitrage_alert = (
            f"24h Quota Efficiency: Images {img_pct:.1f}% ({w24_imgs} imgs) · "
            f"Cold-cache reloads (>40K) {miss_pct:.1f}% ({miss_cnt}x) · "
            f">150K ctx {large_pct:.0f}% turns. Run /compact before pauses or heavy visual batches."
        )

    unsettled_models = []
    for m_name, m_info in sorted((bq_sync.get("unsettled_by_model") or {}).items()):
        unsettled_models.append(
            {
                "model": m_name,
                "calls": int(m_info.get("calls", 0)),
                "usd": round(float(m_info.get("usd", 0.0)), 4),
                "vid_tok": int(m_info.get("vid_tok", 0)),
                "img_tok": int(m_info.get("img_tok", 0)),
                "txt_tok": int(m_info.get("txt_tok", 0)),
                "in_tok": int(m_info.get("in_tok", 0)),
            }
        )

    payload = {
        "generated_at": datetime.now().astimezone().strftime("%Y-%m-%d %H:%M:%S %Z"),
        "generated_at_epoch": int(datetime.now(timezone.utc).timestamp()),
        "subscription": cfg.get("subscription_tier", "Google AI Ultra 5x"),
        "config": cfg,
        "gemini_usage": agy_usage,
        "cloud_ledger": {
            "sync_status": bq_sync.get("status", "unknown"),
            "gcp_account": bq_sync.get("account", os.environ.get("AGENTIC_GCP_ACCOUNT", "")),
            "gcp_project": bq_sync.get("project", os.environ.get("AGENTIC_GCP_PROJECT", "")),
            "latest_export_utc": bq_sync.get("latest_export_utc", ""),
            "latest_usage_end_utc": bq_sync.get("latest_usage_end_utc", ""),
            "total_live_remaining_usd": total_live_usd,
            "total_settled_remaining_usd": total_settled_usd,
            "total_initial_usd": total_initial_usd,
            "settled_bq_used_usd": round(float(bq_sync.get("settled_bq_used_usd", 0.0)), 4),
            "unsettled_live_usd": round(float(bq_sync.get("unsettled_local_usd", 0.0)), 4),
            "gdp_monthly_remaining_usd": gdp_rem,
            "gdp_monthly_initial_usd": gdp_init,
            "prepay_remaining_usd": prepay_rem,
            "prepay_deposited_usd": prepay_info["deposited_usd"],
            "prepay_used_with_tax_usd": prepay_info["used_with_tax_usd"],
            "prepay_tax_rate_pct": prepay_info["tax_rate_pct"],
            "ai_studio_total_remaining_usd": ai_studio_total_rem,
            "free_trial_remaining_usd": ft_rem,
            "free_trial_initial_usd": ft_init,
            "days_to_free_trial_expiry": days_to_ft_exp,
            "days_to_next_gdp_grant": days_to_next_gdp,
            "target_daily_burn_gdp_usd": target_daily_gdp,
            "target_daily_burn_all_usd": target_daily_all,
            "flow_web_clips_this_month": int(flow.get("clips_generated_in_flow_ui", 0)),
            "grants": grants,
            "unsettled_by_model": unsettled_models,
            "recent_transactions": (gdp.get("transactions") or [])[-10:][::-1],
            "live_monitoring_calls": (bq_sync.get("live_monitoring_calls") or [])[:15],
        },
        "arbitrage_alert": arbitrage_alert,
        "claude_preview": collect_claude_preview(official_quotas=official_quotas),
        "claude_usage": claude_usage,
    }

    try:
        with open(WIDGET_CACHE_PATH, "w", encoding="utf-8") as f:
            json.dump(payload, f, indent=2)
    except Exception:
        pass

    try:
        _push_payload_to_firestore(payload, force_push=bool(force_cloud or force_chat))
    except Exception:
        pass

    return payload


def build_demo_telemetry(cfg_overrides=None):
    """
    Returns 100% synthetic, realistic telemetry payload for screenshots, CI, and OSS evaluation.
    Makes ZERO network calls, reads ZERO local transcripts/keychain, and writes ZERO cache files.
    """
    now_utc = datetime.now(timezone.utc)
    now_local = datetime.now().astimezone()

    demo_cfg = DEFAULT_CONFIG.copy()
    demo_cfg.update(
        {
            "subscription_tier": "Demo Workspace (Ultra + Max)",
            "cloud_sync_enabled": False,
            "hud_show_antigravity": True,
            "hud_show_gemini_chat": True,
            "hud_show_claude": True,
        }
    )
    if cfg_overrides:
        demo_cfg.update(cfg_overrides)

    gem_5h_reset = 7560    # 2h 06m remaining -> 58% elapsed - 24% used = +34% FREE -> SEND IT! +34% FREE
    gem_7d_reset = 387072  # 4d 11h remaining -> 36% elapsed - 18% used = +18% FREE
    cld_5h_reset = 11520   # 3h 12m remaining -> 36% elapsed - 31% used = +5% -> ON PACE · SAFE
    cld_7d_reset = 193536  # 2d 05h remaining -> 68% elapsed - 42% used = +26% FREE -> SEND IT! +26% FREE

    gem_5h_iso = (now_utc + timedelta(seconds=gem_5h_reset)).strftime("%Y-%m-%dT%H:%M:%SZ")
    gem_7d_iso = (now_utc + timedelta(seconds=gem_7d_reset)).strftime("%Y-%m-%dT%H:%M:%SZ")
    cld_5h_iso = (now_utc + timedelta(seconds=cld_5h_reset)).strftime("%Y-%m-%dT%H:%M:%SZ")
    cld_7d_iso = (now_utc + timedelta(seconds=cld_7d_reset)).strftime("%Y-%m-%dT%H:%M:%SZ")

    by_day = []
    daily_samples = [
        (164, 24, 2, 1, 3_420_000, 0.45),
        (218, 31, 4, 2, 4_810_000, 1.12),
        (189, 28, 3, 1, 3_950_000, 0.78),
        (242, 36, 5, 2, 5_190_000, 1.35),
        (175, 25, 2, 1, 3_640_000, 0.64),
        (206, 29, 3, 1, 4_290_000, 0.92),
        (156, 21, 3, 1, 3_180_000, 0.58),
    ]
    for offset_idx, (t_cnt, u_cnt, m_cnt, i_eq, tok_cnt, spend) in enumerate(daily_samples):
        day_str = (now_local - timedelta(days=6 - offset_idx)).strftime("%Y-%m-%d")
        by_day.append(
            {
                "date": day_str,
                "turns": t_cnt,
                "user_prompts": u_cnt,
                "media_reads": m_cnt,
                "image_turn_equiv": i_eq,
                "total_tokens": tok_cnt,
                "api_spend_usd": spend,
            }
        )

    sparkline_24h = [0, 0, 0, 2, 5, 11, 16, 14, 9, 12, 18, 22, 15, 8, 6, 14, 19, 24, 17, 12, 9, 15, 11, 8]

    return {
        "generated_at": now_local.strftime("%Y-%m-%d %H:%M:%S %Z"),
        "generated_at_epoch": int(now_utc.timestamp()),
        "subscription": demo_cfg["subscription_tier"],
        "config": demo_cfg,
        "gemini_usage": {
            "quota_source": "demo_synthetic",
            "windows": {
                "5h": {
                    "turns": 72,
                    "user_prompts": 14,
                    "media_reads": 2,
                    "image_turn_equiv": 1,
                    "input_tokens": 410_000,
                    "cache_read_tokens": 1_310_000,
                    "output_tokens": 120_000,
                    "total_tokens": 1_840_000,
                },
                "24h": {
                    "turns": 156,
                    "user_prompts": 29,
                    "media_reads": 3,
                    "image_turn_equiv": 1,
                    "input_tokens": 920_000,
                    "cache_read_tokens": 3_140_000,
                    "output_tokens": 280_000,
                    "total_tokens": 4_340_000,
                    "img_weighted_pct": 2.4,
                    "cache_miss_weighted_pct": 4.1,
                    "cache_miss_count": 1,
                    "large_ctx_pct": 12.0,
                    "active_workers": 2,
                    "avg_turn_sec": 6.4,
                    "avg_wtok_per_turn": 9200,
                },
                "7d": {
                    "turns": 1350,
                    "user_prompts": 210,
                    "media_reads": 9,
                    "image_turn_equiv": 3,
                    "input_tokens": 5_800_000,
                    "cache_read_tokens": 17_200_000,
                    "output_tokens": 1_600_000,
                    "total_tokens": 24_600_000,
                },
            },
            "five_hour_gauge": {
                "used_turns": 72,
                "budget_turns": 300,
                "remaining_turns": 228,
                "used_pct": 24.0,
                "remaining_pct": 76.0,
                "user_prompts": 14,
                "media_reads": 2,
                "image_turn_equiv": 1,
                "total_tokens": 1_840_000,
                "next_turn_rolloff_seconds": gem_5h_reset,
                "full_window_reset_seconds": gem_5h_reset,
                "reset_time_iso": gem_5h_iso,
                "burn_pct_per_hour": 8.2,
                "sustainable_pct_per_hour": 13.7,
                "pace_ratio": 0.6,
                "peak_pace_ratio": 0.85,
                "eta_exhaustion_seconds": 33300,
                "projected_rem_at_reset_pct": 58.8,
                "will_exhaust_before_reset": False,
                "active_workers": 2,
                "avg_turn_sec": 6.4,
                "avg_wtok_per_turn": 9200,
                "est_turns_remaining": 228,
            },
            "weekly_gauge": {
                "used_turns": 1350,
                "budget_turns": 7500,
                "remaining_turns": 6150,
                "used_pct": 18.0,
                "remaining_pct": 82.0,
                "user_prompts": 210,
                "media_reads": 9,
                "image_turn_equiv": 3,
                "total_tokens": 24_600_000,
                "reset_seconds": gem_7d_reset,
                "reset_time_iso": gem_7d_iso,
                "burn_pct_per_hour": 0.25,
                "burn_pct_per_day": 6.0,
                "sustainable_pct_per_day": 15.0,
                "pace_ratio": 0.4,
                "peak_pace_ratio": 0.65,
                "eta_exhaustion_seconds": -1,
                "projected_rem_at_reset_pct": 55.2,
                "will_exhaust_before_reset": False,
                "active_workers": 2,
                "avg_turn_sec": 6.4,
                "avg_wtok_per_turn": 9200,
                "est_turns_remaining": 6150,
            },
            "gemini_web_gauge": {
                "source": "demo_synthetic",
                "web_signed_in": True,
                "signin_chrome_pid": 0,
                "ax_trusted": True,
                "gemini_app_running": False,
                "is_stale": False,
                "sync_badge": "DEMO SYNC",
                "updated_label": "Demo Data",
                "five_hour_used": 20,
                "five_hour_budget": 250,
                "five_hour_remaining": 230,
                "five_hour_used_pct": 8.0,
                "five_hour_remaining_pct": 92.0,
                "five_hour_reset_label": "Resets in 3h 40m",
                "five_hour_reset_seconds": 13200,
                "five_hour_burn_pct_per_hour": 1.8,
                "five_hour_pace_ratio": 0.3,
                "five_hour_peak_pace_ratio": 0.45,
                "five_hour_eta_seconds": -1,
                "five_hour_projected_rem_pct": 85.4,
                "five_hour_will_exhaust": False,
                "weekly_used": 245,
                "weekly_budget": 1750,
                "weekly_remaining": 1505,
                "weekly_used_pct": 14.0,
                "weekly_remaining_pct": 86.0,
                "weekly_reset_label": "Resets in 4d 6h",
                "weekly_reset_seconds": 367200,
            },
            "models_5h": [
                {"model": "gemini-2.5-pro", "turns": 48, "input_tokens": 290_000, "output_tokens": 86_000, "total_tokens": 1_320_000},
                {"model": "gemini-2.5-flash", "turns": 24, "input_tokens": 120_000, "output_tokens": 34_000, "total_tokens": 520_000},
            ],
            "models_7d": [
                {"model": "gemini-2.5-pro", "turns": 920, "input_tokens": 4_100_000, "output_tokens": 1_150_000, "total_tokens": 17_900_000},
                {"model": "gemini-2.5-flash", "turns": 430, "input_tokens": 1_700_000, "output_tokens": 450_000, "total_tokens": 6_700_000},
            ],
            "by_day": by_day,
            "sparkline_24h": sparkline_24h,
        },
        "cloud_ledger": {
            "sync_status": "demo_synthetic",
            "gcp_account": "developer@example.com",
            "gcp_project": "demo-ai-studio",
            "latest_export_utc": (now_utc - timedelta(minutes=14)).strftime("%Y-%m-%dT%H:%M:%SZ"),
            "latest_usage_end_utc": (now_utc - timedelta(minutes=1)).strftime("%Y-%m-%dT%H:%M:%SZ"),
            "total_live_remaining_usd": 175.0,
            "total_settled_remaining_usd": 175.0,
            "total_initial_usd": 365.0,
            "settled_bq_used_usd": 190.0,
            "unsettled_live_usd": 0.42,
            "gdp_monthly_remaining_usd": 15.0,
            "gdp_monthly_initial_usd": 40.0,
            "prepay_remaining_usd": 10.0,
            "prepay_deposited_usd": 25.0,
            "prepay_used_with_tax_usd": 15.0,
            "prepay_tax_rate_pct": 1.0,
            "ai_studio_total_remaining_usd": 25.0,
            "free_trial_remaining_usd": 150.0,
            "free_trial_initial_usd": 300.0,
            "days_to_free_trial_expiry": 49,
            "days_to_next_gdp_grant": 19,
            "target_daily_burn_gdp_usd": 0.79,
            "target_daily_burn_all_usd": 3.57,
            "flow_web_clips_this_month": 2,
            "grants": [
                {
                    "credit_name": "Developer Monthly AI Studio Grant",
                    "credit_id": "DEMO_CREDIT_TYPE_MONTHLY",
                    "type": "MONTHLY_GRANT",
                    "issued_date": now_local.replace(day=1).strftime("%Y-%m-%d"),
                    "expires_date": (now_local + timedelta(days=19)).strftime("%Y-%m-%d"),
                    "initial_usd": 40.0,
                    "remaining_usd": 15.0,
                    "settled_remaining_usd": 15.0,
                },
                {
                    "credit_name": "Cloud Platform Trial Pool",
                    "credit_id": "DEMO_FreeTrial",
                    "type": "FREE_TRIAL",
                    "issued_date": (now_local - timedelta(days=41)).strftime("%Y-%m-%d"),
                    "expires_date": (now_local + timedelta(days=49)).strftime("%Y-%m-%d"),
                    "initial_usd": 300.0,
                    "remaining_usd": 150.0,
                    "settled_remaining_usd": 150.0,
                },
            ],
            "unsettled_by_model": [
                {
                    "model": "gemini-2.5-pro",
                    "calls": 18,
                    "usd": 0.34,
                    "vid_tok": 0,
                    "img_tok": 2580,
                    "txt_tok": 42000,
                    "in_tok": 44580,
                },
                {
                    "model": "gemini-2.5-flash",
                    "calls": 24,
                    "usd": 0.08,
                    "vid_tok": 0,
                    "img_tok": 0,
                    "txt_tok": 31000,
                    "in_tok": 31000,
                },
            ],
            "recent_transactions": [
                {
                    "timestamp": (now_local - timedelta(hours=3)).strftime("%Y-%m-%d %H:%M"),
                    "item": "AI Studio Batch Eval",
                    "units": 12.0,
                    "cost_usd": 0.42,
                    "note": "Demo sample transaction",
                }
            ],
            "live_monitoring_calls": [
                {
                    "utc": (now_utc - timedelta(minutes=2)).strftime("%Y-%m-%dT%H:%M:%SZ"),
                    "local": (now_local - timedelta(minutes=2)).strftime("%Y-%m-%d %H:%M:%S"),
                    "model": "gemini-2.5-pro",
                    "count": 4,
                    "latency_s": 1.8,
                    "cost_usd": 0.09,
                    "detail": "42K ctx · 0 img",
                    "settled": False,
                },
                {
                    "utc": (now_utc - timedelta(minutes=11)).strftime("%Y-%m-%dT%H:%M:%SZ"),
                    "local": (now_local - timedelta(minutes=11)).strftime("%Y-%m-%d %H:%M:%S"),
                    "model": "gemini-2.5-flash",
                    "count": 7,
                    "latency_s": 0.7,
                    "cost_usd": 0.02,
                    "detail": "19K ctx · cached",
                    "settled": True,
                },
            ],
        },
        "arbitrage_alert": (
            "24h Quota Efficiency: Images 2.4% (3 imgs) · "
            "Cold-cache reloads (>40K) 4.1% (1x) · >150K ctx 12% turns. "
            "Cache hit rate healthy — pace sustainable."
        ),
        "claude_preview": {
            "installed": True,
            "status": "Demo · Claude Code + OAuth Ready",
            "local_sessions_detected": 4,
            "agy_3p_5h_remaining_pct": 69.0,
            "agy_3p_weekly_remaining_pct": 58.0,
            "agy_3p_5h_reset_seconds": cld_5h_reset,
            "agy_3p_weekly_reset_seconds": cld_7d_reset,
        },
        "claude_usage": {
            "quota_source": "demo_synthetic",
            "subscription_type": "max",
            "auth_expired": False,
            "five_hour_gauge": {
                "used_turns": 48,
                "budget_turns": 155,
                "remaining_turns": 107,
                "used_pct": 31.0,
                "remaining_pct": 69.0,
                "user_prompts": 11,
                "media_reads": 0,
                "image_turn_equiv": 0,
                "total_tokens": 1_420_000,
                "next_turn_rolloff_seconds": cld_5h_reset,
                "full_window_reset_seconds": cld_5h_reset,
                "reset_time_iso": cld_5h_iso,
                "burn_pct_per_hour": 9.6,
                "sustainable_pct_per_hour": 13.8,
                "pace_ratio": 0.7,
                "peak_pace_ratio": 0.92,
                "eta_exhaustion_seconds": 25800,
                "projected_rem_at_reset_pct": 38.3,
                "will_exhaust_before_reset": False,
                "active_workers": 1,
                "avg_turn_sec": 7.1,
                "avg_wtok_per_turn": 11400,
                "est_turns_remaining": 107,
            },
            "weekly_gauge": {
                "used_turns": 630,
                "budget_turns": 1500,
                "remaining_turns": 870,
                "used_pct": 42.0,
                "remaining_pct": 58.0,
                "user_prompts": 145,
                "media_reads": 0,
                "image_turn_equiv": 0,
                "total_tokens": 18_900_000,
                "reset_seconds": cld_7d_reset,
                "reset_time_iso": cld_7d_iso,
                "burn_pct_per_hour": 0.27,
                "burn_pct_per_day": 6.5,
                "sustainable_pct_per_day": 21.6,
                "pace_ratio": 0.3,
                "peak_pace_ratio": 0.55,
                "eta_exhaustion_seconds": -1,
                "projected_rem_at_reset_pct": 43.5,
                "will_exhaust_before_reset": False,
                "active_workers": 1,
                "avg_turn_sec": 7.1,
                "avg_wtok_per_turn": 11400,
                "est_turns_remaining": 870,
            },
        },
    }


def main():
    parser = argparse.ArgumentParser(description="Agentic Widget Telemetry Engine")
    parser.add_argument("--demo", action="store_true", help="Emit 100% synthetic demo telemetry with zero personal data or network calls")
    parser.add_argument("--force-cloud", action="store_true", help="Force live BigQuery + Cloud Monitoring sync")
    parser.add_argument("--sync-chat", action="store_true", help="Force live headless gemini.google.com/usage sync")
    parser.add_argument("--open-gemini-web-login", action="store_true", help="Open 1-time Google Chrome login for gemini.google.com/usage")
    parser.add_argument("--open-claude-login", action="store_true", help="Launch claude auth login to refresh expired 30-day Anthropic OAuth")
    parser.add_argument("--pair-android", action="store_true", help="Provision Firebase sync user, push snapshot, and emit Android pairing URI")
    parser.add_argument("--include-agy-token", action="store_true", help="Embed offline Antigravity refresh_token inside --pair-android URI")
    parser.add_argument("--rotate-android-pair", action="store_true", help="Create a fresh Firebase sync user/UID for Android pairing")
    parser.add_argument("--set-cloud-sync", choices=["true", "false"], help="Enable/disable Firebase Firestore background sync pushes from Mac")
    parser.add_argument("--set-layout", choices=["horizontal", "vertical", "compact"], help="Persist HUD layout mode")
    parser.add_argument("--set-pace-style", choices=["dual_ring", "ghost_arc", "runway_bar"], help="Persist velocity visualization style")
    parser.add_argument(
        "--set-gauge-mode",
        choices=["classic", "chrono_zone", "pace_vector", "tank_countdown", "daytona_coupled"],
        help="Persist gauge cluster architecture (classic vs 360/270 automotive styles 1-4)",
    )
    parser.add_argument("--set-show-agy", choices=["true", "false"], help="Collapse/expand Antigravity section on HUD")
    parser.add_argument("--set-show-chat", choices=["true", "false"], help="Collapse/expand Gemini Chat section on HUD")
    parser.add_argument("--set-show-claude", choices=["true", "false"], help="Collapse/expand Claude section on HUD")
    parser.add_argument("--set-poll-interval", type=int, help="Update polling interval in seconds (0 = manual)")
    parser.add_argument("--set-vu-decay", type=int, help="Update VU peak-hold retraction time in minutes (15, 30, 60, 120, or 0=Hold)")
    parser.add_argument("--set-5h-budget", type=int, help="Update fallback 5-hour turn budget")
    parser.add_argument("--set-7d-budget", type=int, help="Update fallback 7-day weekly turn budget")
    parser.add_argument("--log-web-prompt", type=int, default=0, help="Increment Gemini Web App prompt count")
    parser.add_argument("--reset-web-5h", action="store_true", help="Reset manual Gemini Web 5h counter")
    parser.add_argument("--add-prepay", type=float, help="Add a manual Prepay - AI Studio Visa top-up amount in USD (e.g. 20.0)")
    parser.add_argument("--set-prepay-balance", type=float, help="Sync exact Prepay - AI Studio ending balance in USD from Google Cloud Console")
    args = parser.parse_args()

    is_demo = bool(args.demo) or os.environ.get("AGENTIC_DEMO_MODE", "").strip().lower() in ("1", "true", "yes")
    if is_demo:
        demo_overrides = {}
        if args.set_layout:
            demo_overrides["hud_layout_mode"] = args.set_layout
        if args.set_pace_style:
            demo_overrides["pace_visual_style"] = args.set_pace_style
        if args.set_gauge_mode:
            demo_overrides["gauge_cluster_mode"] = args.set_gauge_mode
        if args.set_show_agy:
            demo_overrides["hud_show_antigravity"] = (args.set_show_agy == "true")
        if args.set_show_chat:
            demo_overrides["hud_show_gemini_chat"] = (args.set_show_chat == "true")
        if args.set_show_claude:
            demo_overrides["hud_show_claude"] = (args.set_show_claude == "true")
        if args.set_poll_interval is not None and args.set_poll_interval >= 0:
            demo_overrides["refresh_interval_seconds"] = args.set_poll_interval
        if args.set_vu_decay is not None and args.set_vu_decay >= 0:
            demo_overrides["vu_peak_decay_minutes"] = args.set_vu_decay
        print(json.dumps(build_demo_telemetry(demo_overrides), indent=2))
        return

    cfg = load_widget_config()
    changed = False
    if args.set_layout:
        cfg["hud_layout_mode"] = args.set_layout
        changed = True
    if args.set_pace_style:
        cfg["pace_visual_style"] = args.set_pace_style
        changed = True
    if args.set_gauge_mode:
        cfg["gauge_cluster_mode"] = args.set_gauge_mode
        changed = True
    if args.set_show_agy:
        cfg["hud_show_antigravity"] = (args.set_show_agy == "true")
        changed = True
    if args.set_show_chat:
        cfg["hud_show_gemini_chat"] = (args.set_show_chat == "true")
        changed = True
    if args.set_show_claude:
        cfg["hud_show_claude"] = (args.set_show_claude == "true")
        changed = True
    if args.set_cloud_sync:
        cfg["cloud_sync_enabled"] = (args.set_cloud_sync == "true")
        changed = True
    if args.set_poll_interval is not None and args.set_poll_interval >= 0:
        cfg["refresh_interval_seconds"] = args.set_poll_interval
        changed = True
    if args.set_vu_decay is not None and args.set_vu_decay >= 0:
        cfg["vu_peak_decay_minutes"] = args.set_vu_decay
        changed = True
        try:
            if os.path.exists(VU_PEAK_CACHE_PATH):
                os.remove(VU_PEAK_CACHE_PATH)
        except Exception:
            pass
    if args.set_5h_budget is not None and args.set_5h_budget > 0:
        cfg["five_hour_turn_budget"] = args.set_5h_budget
        changed = True
    if args.set_7d_budget is not None and args.set_7d_budget > 0:
        cfg["weekly_turn_budget"] = args.set_7d_budget
        changed = True
    if args.log_web_prompt:
        cfg["gemini_web_5h_manual_prompts"] = max(0, int(cfg.get("gemini_web_5h_manual_prompts", 0)) + args.log_web_prompt)
        cfg["gemini_web_7d_manual_prompts"] = max(0, int(cfg.get("gemini_web_7d_manual_prompts", 0)) + args.log_web_prompt)
        changed = True
    if args.reset_web_5h:
        cfg["gemini_web_5h_manual_prompts"] = 0
        changed = True
    if args.open_gemini_web_login:
        cfg["hud_show_gemini_chat"] = True
        changed = True
    if changed:
        save_widget_config(cfg)

    if args.open_gemini_web_login:
        open_gemini_web_login_window()
    if args.open_claude_login:
        open_claude_cli_login()

    if args.add_prepay is not None and args.add_prepay > 0:
        ledger = load_credit_ledger()
        gdp_pool = ledger.setdefault("pools", {}).setdefault("gdp_cloud_ai_studio_credits", {})
        pw = gdp_pool.setdefault("prepay_wallet", {"total_deposited_usd": 0.0, "tax_rate": 0.01, "deposits": []})
        amt = round(float(args.add_prepay), 2)
        pw["total_deposited_usd"] = round(float(pw.get("total_deposited_usd", 0.0)) + amt, 2)
        if pw.get("synced_balance_usd") is not None:
            pw["synced_balance_usd"] = round(float(pw["synced_balance_usd"]) + amt, 2)
        pw["remaining_usd"] = round(float(pw.get("remaining_usd", 0.0)) + amt, 2)
        pw.setdefault("deposits", []).append(
            {
                "date": datetime.now().strftime("%Y-%m-%d"),
                "amount_usd": amt,
                "note": "Prepay - AI Studio manual top-up",
            }
        )
        save_credit_ledger(ledger)

    if args.set_prepay_balance is not None and args.set_prepay_balance >= 0:
        ledger = load_credit_ledger()
        gdp_pool = ledger.setdefault("pools", {}).setdefault("gdp_cloud_ai_studio_credits", {})
        pw = gdp_pool.setdefault("prepay_wallet", {"total_deposited_usd": 0.0, "tax_rate": 0.01, "deposits": []})
        cloud_cached = poll_cloud_and_bq(ledger, force_cloud=False, ttl_sec=86400)
        bq_s = cloud_cached.get("bq_sync", {})
        cur_info = _compute_prepay_wallet(gdp_pool, bq_s, gdp_pool.get("grants", []))
        target_bal = round(float(args.set_prepay_balance), 2)
        pw["total_deposited_usd"] = round(cur_info["used_with_tax_usd"] + target_bal, 2)
        pw["synced_balance_usd"] = target_bal
        pw["synced_at_utc"] = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        pw["remaining_usd"] = target_bal
        save_credit_ledger(ledger)

    if args.pair_android:
        result = generate_android_pairing_payload(
            include_agy_token=bool(args.include_agy_token),
            rotate=bool(args.rotate_android_pair),
        )
        print(json.dumps(result, indent=2))
        return

    data = build_full_telemetry(force_cloud=args.force_cloud, force_chat=args.sync_chat)
    print(json.dumps(data, indent=2))


if __name__ == "__main__":
    main()
