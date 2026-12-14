import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import update_rate  # noqa: E402

PAGE = '''
<div data-post="dollar_ly/1639"><div class="tgme_widget_message_text js-message_text" dir="auto">يوم الاثنين<br/>دولار <i class="emoji"><b>💵</b></i>= <tg-spoiler>11.77</tg-spoiler> دينار<br/>صُكـوك <i class="emoji"><b>💸</b></i>= <tg-spoiler>12.06</tg-spoiler> دينار</div>
<time datetime="2026-12-14T15:35:01+00:00"></time></div>
<div data-post="dollar_ly/1640"><div class="tgme_widget_message_text js-message_text" dir="auto"><b>إغلاق</b> يوم الاثنين<br/><br/>دولار <i class="emoji"><b>💵</b></i>= <tg-spoiler>11.80</tg-spoiler> دينار<br/>يورو <i class="emoji"><b>💶</b></i>= <tg-spoiler>12.66</tg-spoiler> دينار<br/>صُكـوك <i class="emoji"><b>💸</b></i>= <tg-spoiler>12.04</tg-spoiler> دينار</div>
<time datetime="2026-12-14T16:22:55+00:00"></time></div>
<div data-post="dollar_ly/1641"><div class="tgme_widget_message_text js-message_text" dir="auto">إضغط على مكان السعر يطلع مباشر</div>
<time datetime="2026-12-14T17:00:00+00:00"></time></div>
'''


class ParseTest(unittest.TestCase):
    def test_takes_newest_post_with_a_rate(self):
        r = update_rate.latest_rate(PAGE)
        self.assertEqual(r["usd_lyd_black_market"], 11.80)
        self.assertEqual(r["usd_lyd_cheque"], 12.04)
        self.assertEqual(r["source"], "https://t.me/dollar_ly/1640")
        self.assertEqual(r["updated_at"], "2026-12-14T16:22:55+00:00")

    def test_euro_is_not_taken_as_dollar(self):
        page = PAGE.replace("دولار <i", "XXX <i")
        self.assertIsNone(update_rate.latest_rate(page))


if __name__ == "__main__":
    unittest.main()
