#!/usr/bin/env python3
"""Update config/rates.json with the latest black-market USD->LYD rate.

Source: the public web preview of the Telegram channel "سعر الدولار في ليبيا"
(https://t.me/s/dollar_ly). Posts look like:

    إغلاق يوم الاثنين - 2026/12/14 || 6:20
    دولار 💵= 11.80 دينار
    صُكـوك 💸= 12.04 دينار

Uses only the Python standard library. Exit code 0 even when nothing changes;
non-zero only on errors, so the GitHub Action shows a failure we can look at.
"""
from __future__ import annotations

import html
import json
import re
import sys
import urllib.request
from pathlib import Path

CHANNEL = "dollar_ly"
URL = f"https://t.me/s/{CHANNEL}"
RATES_FILE = Path(__file__).resolve().parent.parent / "config" / "rates.json"

# Sanity limits: reject values that are clearly a parsing mistake.
MIN_RATE, MAX_RATE = 3.0, 40.0
MAX_JUMP = 0.25  # refuse a change of more than 25% from the saved rate

CASH_RE = re.compile(r"دولار[^=\n]{0,6}=\s*([0-9]+(?:[.,][0-9]+)?)\s*دينار")
CHEQUE_RE = re.compile(r"ص\S*ك\S*وك[^=\n]{0,6}=\s*([0-9]+(?:[.,][0-9]+)?)\s*دينار")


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
    """Newest post that contains a cash dollar rate."""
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


def main() -> int:
    req = urllib.request.Request(URL, headers={"User-Agent": "Mozilla/5.0 (rates-updater)"})
    with urllib.request.urlopen(req, timeout=30) as res:
        page = res.read().decode("utf-8", "replace")

    new = latest_rate(page)
    if new is None:
        print("No dollar rate found in the channel page.", file=sys.stderr)
        return 1

    old = json.loads(RATES_FILE.read_text(encoding="utf-8")) if RATES_FILE.exists() else {}
    old_rate = old.get("usd_lyd_black_market")
    if old.get("source") and old_rate and abs(new["usd_lyd_black_market"] - old_rate) / old_rate > MAX_JUMP:
        print(f"Refusing suspicious jump {old_rate} -> {new['usd_lyd_black_market']}", file=sys.stderr)
        return 1

    if old.get("source") == new["source"] and old_rate == new["usd_lyd_black_market"]:
        print(f"No change ({old_rate}).")
        return 0

    new["note"] = "Updated automatically from the Telegram channel. Do not edit by hand unless the updater is broken."
    RATES_FILE.write_text(json.dumps(new, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Updated: {old_rate} -> {new['usd_lyd_black_market']} ({new['source']})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
