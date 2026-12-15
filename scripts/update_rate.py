#!/usr/bin/env python3
"""Update config/rates.json with the latest black-market USD->LYD rate.

Sources: the public web previews of two Telegram channels.
  - Main:   "سعر الدولار في ليبيا"  https://t.me/s/dollar_ly
            دولار 💵= 11.80 دينار   /   صُكـوك 💸= 12.04 دينار
  - Backup: "سعر الدولار ليبيا"     https://t.me/s/libya_dollar
            💵 الدولار=11.80دينار   /   💳 الصك=12.06 دينار

The main channel is used unless it fails, has no rate, or its newest rate is
more than BACKUP_AFTER_HOURS older than the backup's.

Safety:
  - A rate outside MIN_RATE..MAX_RATE is ignored as a parsing mistake.
  - A change of more than MAX_JUMP is not applied straight away. It is saved
    as "pending"; if the next check still sees it, it is real and applied.
    Either way the workflow opens a GitHub issue so the owner gets an email.
  - "checked_at" is refreshed once a day even when the rate is unchanged, so
    the repository stays active and GitHub keeps the schedule running.
  - "manual": true means the owner set the rate by hand in the admin page
    (wazna.ly/admin). The rate is then left alone; only "checked_at" and
    "channel_rate" (what the channels say now, for the owner) are refreshed.

Writes "jump=<text>" to $GITHUB_OUTPUT when a big jump is seen.
Uses only the Python standard library. Exits 1 only when no source works.
"""
from __future__ import annotations

import html
import json
import os
import re
import sys
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

MAIN, BACKUP = "dollar_ly", "libya_dollar"
RATES_FILE = Path(__file__).resolve().parent.parent / "config" / "rates.json"

MIN_RATE, MAX_RATE = 3.0, 40.0
MAX_JUMP = 0.25
BACKUP_AFTER_HOURS = 12
CONFIRM_TOLERANCE = 0.02  # the second sighting may differ by up to 2%
NOTE = "Updated automatically from Telegram. Do not edit by hand unless the updater is broken."

NUM = r"([0-9]+(?:[.,][0-9]+)?)"
CASH_RE = re.compile(r"دولار[^=\n]{0,6}=\s*" + NUM + r"\s*دينار")
CHEQUE_RE = re.compile(r"(?:ص\S*ك\S*وك|الصك)[^=\n]{0,6}=\s*" + NUM + r"\s*دينار")


def post_texts(page: str) -> list[tuple[str, str, str]]:
    """Return (post_id, iso_time, plain_text) for each post, oldest first."""
    posts = []
    for chunk in page.split('data-post="')[1:]:
        post_id = chunk[: chunk.index('"')]
        m = re.search(r'<div class="tgme_widget_message_text[^>]*>(.*?)</div>', chunk, re.S)
        t = re.search(r'<time datetime="([^"]+)"', chunk)
        if not m or not t:
            continue
        text = re.sub(r"<br\s*/?>", "\n", m.group(1))
        text = html.unescape(re.sub(r"<[^>]+>", "", text))
        posts.append((post_id, t.group(1), text))
    return posts


def latest_rate(page: str) -> dict | None:
    """Newest post that contains a sensible cash dollar rate."""
    for post_id, when, text in reversed(post_texts(page)):
        m = CASH_RE.search(text)
        if not m:
            continue
        rate = float(m.group(1).replace(",", "."))
        if not MIN_RATE <= rate <= MAX_RATE:
            continue
        result = {
            "usd_lyd_black_market": rate,
            "updated_at": when,
            "source": f"https://t.me/{post_id}",
        }
        c = CHEQUE_RE.search(text)
        if c:
            result["usd_lyd_cheque"] = float(c.group(1).replace(",", "."))
        return result
    return None


def _time(r: dict) -> datetime:
    return datetime.fromisoformat(r["updated_at"])


def choose(main: dict | None, backup: dict | None) -> dict | None:
    """Prefer the main channel unless it is missing or clearly behind."""
    if main is None:
        return backup
    if backup is None:
        return main
    behind = (_time(backup) - _time(main)).total_seconds() / 3600
    return backup if behind > BACKUP_AFTER_HOURS else main


def decide(old: dict, new: dict, now: datetime) -> tuple[dict, str | None]:
    """Return (contents to save, jump message or None)."""
    today = now.date().isoformat()
    if old.get("manual"):
        saved = dict(old)
        saved["checked_at"] = today
        saved["channel_rate"] = new["usd_lyd_black_market"]
        return saved, None

    old_rate = old.get("usd_lyd_black_market")
    rate = new["usd_lyd_black_market"]
    jump = None

    if old_rate and abs(rate - old_rate) / old_rate > MAX_JUMP:
        pending = old.get("pending") or {}
        seen = pending.get("usd_lyd_black_market")
        if seen and abs(rate - seen) / seen <= CONFIRM_TOLERANCE:
            jump = f"Confirmed and applied a big change: {old_rate} -> {rate} LYD ({new['source']})"
        else:
            saved = dict(old)
            saved["pending"] = {**new, "first_seen": now.isoformat(timespec="seconds")}
            saved["checked_at"] = today
            msg = (f"Big change seen: {old_rate} -> {rate} LYD ({new['source']}). "
                   "Not applied yet; it will be applied if the next check (in about 2 hours) still shows it.")
            return saved, msg

    saved = {**new, "checked_at": today, "note": NOTE}
    return saved, jump


def fetch(channel: str) -> dict | None:
    try:
        req = urllib.request.Request(f"https://t.me/s/{channel}",
                                     headers={"User-Agent": "Mozilla/5.0 (rates-updater)"})
        with urllib.request.urlopen(req, timeout=30) as res:
            return latest_rate(res.read().decode("utf-8", "replace"))
    except Exception as e:  # noqa: BLE001 - any failure means "use the other source"
        print(f"{channel}: {e}", file=sys.stderr)
        return None


def main() -> int:
    main_r, backup_r = fetch(MAIN), fetch(BACKUP)
    print(f"main={main_r and main_r['usd_lyd_black_market']} backup={backup_r and backup_r['usd_lyd_black_market']}")
    new = choose(main_r, backup_r)
    if new is None:
        print("No dollar rate found in either channel.", file=sys.stderr)
        return 1

    old = json.loads(RATES_FILE.read_text(encoding="utf-8")) if RATES_FILE.exists() else {}
    saved, jump = decide(old, new, datetime.now(timezone.utc))
    if saved != old:
        RATES_FILE.write_text(json.dumps(saved, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Saved rate {saved['usd_lyd_black_market']} from {saved.get('source')}")
    if jump:
        print(jump)
        out = os.environ.get("GITHUB_OUTPUT")
        if out:
            with open(out, "a", encoding="utf-8") as f:
                f.write(f"jump={jump}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
