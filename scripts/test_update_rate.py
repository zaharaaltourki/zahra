import sys
import unittest
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import update_rate as u  # noqa: E402

PAGE = '''
<div data-post="dollar_ly/1639"><div class="tgme_widget_message_text js-message_text" dir="auto">يوم الاثنين<br/>دولار <i class="emoji"><b>💵</b></i>= <tg-spoiler>11.77</tg-spoiler> دينار<br/>صُكـوك <i class="emoji"><b>💸</b></i>= <tg-spoiler>12.06</tg-spoiler> دينار</div>
<time datetime="2026-12-14T15:35:01+00:00"></time></div>
<div data-post="dollar_ly/1640"><div class="tgme_widget_message_text js-message_text" dir="auto"><b>إغلاق</b> يوم الاثنين<br/><br/>دولار <i class="emoji"><b>💵</b></i>= <tg-spoiler>11.80</tg-spoiler> دينار<br/>يورو <i class="emoji"><b>💶</b></i>= <tg-spoiler>12.66</tg-spoiler> دينار<br/>صُكـوك <i class="emoji"><b>💸</b></i>= <tg-spoiler>12.04</tg-spoiler> دينار</div>
<time datetime="2026-12-14T16:22:55+00:00"></time></div>
<div data-post="dollar_ly/1641"><div class="tgme_widget_message_text js-message_text" dir="auto">إضغط على مكان السعر يطلع مباشر</div>
<time datetime="2026-12-14T17:00:00+00:00"></time></div>
'''

BACKUP_PAGE = '''
<div data-post="libya_dollar/6989"><div class="tgme_widget_message_text js-message_text" dir="auto"><b>(اليوم الاثنين)2026/12/14{اخر تحديث}<br/></b><b><i class="emoji"><b>💵</b></i></b><b> الدولار=11.80دينار<i class="emoji"><b>🔺</b></i><br/></b><b><i class="emoji"><b>💶</b></i> اليورو=12.66دينار<br/></b><b><i class="emoji"><b>💳</b></i> الصك=12.06 دينار</b></div>
<time datetime="2026-12-14T17:20:41+00:00"></time></div>
'''

NOW = datetime(2026, 12, 15, 9, 0, tzinfo=timezone.utc)


def rate(v, when="2026-12-14T16:22:55+00:00", src="https://t.me/dollar_ly/1640"):
    return {"usd_lyd_black_market": v, "updated_at": when, "source": src}


class ParseTest(unittest.TestCase):
    def test_takes_newest_post_with_a_rate(self):
        r = u.latest_rate(PAGE)
        self.assertEqual(r["usd_lyd_black_market"], 11.80)
        self.assertEqual(r["usd_lyd_cheque"], 12.04)
        self.assertEqual(r["source"], "https://t.me/dollar_ly/1640")
        self.assertEqual(r["updated_at"], "2026-12-14T16:22:55+00:00")

    def test_euro_is_not_taken_as_dollar(self):
        page = PAGE.replace("دولار <i", "XXX <i")
        self.assertIsNone(u.latest_rate(page))

    def test_backup_channel_format(self):
        r = u.latest_rate(BACKUP_PAGE)
        self.assertEqual(r["usd_lyd_black_market"], 11.80)
        self.assertEqual(r["usd_lyd_cheque"], 12.06)
        self.assertEqual(r["source"], "https://t.me/libya_dollar/6989")


class ChooseTest(unittest.TestCase):
    def test_main_preferred(self):
        m, b = rate(11.8), rate(11.9, "2026-12-14T20:00:00+00:00", "b")
        self.assertIs(u.choose(m, b), m)

    def test_backup_when_main_missing(self):
        b = rate(11.9, src="b")
        self.assertIs(u.choose(None, b), b)

    def test_backup_when_main_is_far_behind(self):
        m, b = rate(11.8), rate(12.1, "2026-12-15T08:00:00+00:00", "b")
        self.assertIs(u.choose(m, b), b)

    def test_nothing(self):
        self.assertIsNone(u.choose(None, None))


class DecideTest(unittest.TestCase):
    def test_normal_change_applied_with_daily_mark(self):
        saved, jump = u.decide(rate(11.8), rate(11.9), NOW)
        self.assertEqual(saved["usd_lyd_black_market"], 11.9)
        self.assertEqual(saved["checked_at"], "2026-12-15")
        self.assertIsNone(jump)

    def test_unchanged_same_day_writes_nothing_new(self):
        first, _ = u.decide(rate(11.8), rate(11.8), NOW)
        again, _ = u.decide(first, rate(11.8), NOW)
        self.assertEqual(first, again)

    def test_unchanged_next_day_updates_daily_mark(self):
        first, _ = u.decide(rate(11.8), rate(11.8), NOW)
        later, _ = u.decide(first, rate(11.8), datetime(2026, 12, 16, 9, tzinfo=timezone.utc))
        self.assertEqual(later["checked_at"], "2026-12-16")

    def test_big_jump_waits_then_is_confirmed(self):
        old = {**rate(11.8), "checked_at": "2026-12-14"}
        held, msg = u.decide(old, rate(16.0, src="x"), NOW)
        self.assertEqual(held["usd_lyd_black_market"], 11.8)  # not applied yet
        self.assertEqual(held["pending"]["usd_lyd_black_market"], 16.0)
        self.assertIn("Not applied yet", msg)

        applied, msg2 = u.decide(held, rate(16.2, src="y"), NOW)  # within 2%
        self.assertEqual(applied["usd_lyd_black_market"], 16.2)
        self.assertNotIn("pending", applied)
        self.assertIn("Confirmed", msg2)

    def test_one_off_typo_is_dropped(self):
        held, _ = u.decide(rate(11.8), rate(118.0 / 10 * 2), NOW)  # 23.6, a jump
        back, msg = u.decide(held, rate(11.85), NOW)
        self.assertEqual(back["usd_lyd_black_market"], 11.85)
        self.assertNotIn("pending", back)
        self.assertIsNone(msg)

    def test_manual_rate_from_admin_is_kept(self):
        old = {**rate(12.5), "manual": True, "checked_at": "2026-12-14"}
        saved, msg = u.decide(old, rate(11.8), NOW)
        self.assertEqual(saved["usd_lyd_black_market"], 12.5)
        self.assertTrue(saved["manual"])
        self.assertEqual(saved["channel_rate"], 11.8)
        self.assertEqual(saved["checked_at"], "2026-12-15")
        self.assertIsNone(msg)


if __name__ == "__main__":
    unittest.main()
