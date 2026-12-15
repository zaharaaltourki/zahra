# وزنة (Wazna) — Gold prices for Libya

A simple Arabic app (Android and iPhone) that helps people in Libya who don't know much about gold:

- **Prices:** price per gram in Libyan dinars for 24, 22, 21, 18 and 14 karat, silver 999 and 925, and the English gold lira.
- **Valuation (التقدير):** weight + karat + workmanship → fair buy price and approximate sell price.
- **Zakat calculator:** nisab check, 2.5% amount, and the hawl (lunar year) due date.
- **Hallmark check (التحقق من الدمغة):** what the stamp numbers mean and how to spot plated gold.
- **Look, from Libyan culture:** colours of the burgundy, black, white and gold woven Libyan fabric. A burgundy header with a woven band underneath (checkered teeth, black diamonds with gold eyes, hourglasses), the main gold price in an arch like a Tripoli medina door with gold-and-black square studs, Ghadames triangle dividers, and Ruqaa lettering for the name and titles. **Light and dark mode:** Settings → Appearance (light or dark; light by default). Bottom tabs: Prices · Valuation · Zakat · More.
- **Learn:** short beginner lessons.
- **Settings:** language (العربية / English — also a one-tap button on the home screen), override the dollar rate.


## How prices are calculated

```
LYD per gram (24k) = gold ounce in USD ÷ 31.1035 × black-market USD→LYD rate
LYD per gram (21k) = 24k price × 21/24
```

- Gold and silver ounce prices: [gold-api.com](https://gold-api.com) (free, no key).
- Black-market dollar rate: the public Telegram channel **سعر الدولار في ليبيا** ([t.me/dollar_ly](https://t.me/dollar_ly)),
  with [t.me/libya_dollar](https://t.me/libya_dollar) as a backup. The backup is used when the main channel fails,
  has no rate, or is more than 12 hours behind.
  The GitHub Action `Update dollar rate` checks every 2 hours and commits the cash dollar rate to
  `config/rates.json`; every phone picks it up on its next refresh. Users can also type their own rate in Settings.
  - **Keeps itself running:** once a day it refreshes `checked_at` even if the rate is the same, so the repository
    stays active and GitHub never pauses the schedule (it pauses schedules after 60 days without activity).
  - **Big jumps (over 25%)** are held as `pending` and applied only if the next check still shows them, so a typo
    in a post is ignored but a real jump goes through about 2 hours later. Either way an issue is opened, which
    emails the repository owner.
  - **In the app:** if the rate is more than 2 days old, a note warns that it may be out of date. Settings shows when
    the rate was last posted and when it was last checked.

## Today's prices image

Prices tab → share button (or More → صورة أسعار اليوم للنشر). It makes a 1080×1350 image (the 4:5 size Facebook and
Instagram show largest) with today's 24/22/21/18k gram prices, the gold lira, silver, the dollar rate and the website
link, in the app's language. On phones it opens the share sheet (Facebook, WhatsApp, save to photos); on a computer
it downloads the PNG.

## Admin page (owner only)

`wazna.ly/admin/` (source: `web/admin/index.html`) lets the owner:

- set the dollar rate by hand (`"manual": true` in `config/rates.json`; the
  updater then leaves the rate alone and only records what Telegram says in
  `channel_rate`), or go back to automatic;
- start the Telegram check now and see the updater's recent runs;
- show or hide an announcement at the top of the prices page
  (`config/site.json`, read live by the app);
- change the app's main explanation texts (About, notes on the prices,
  valuation, zakat, hallmarks and share pages). Their built-in Arabic and
  English versions live in `lib/site_texts.dart`; the owner's versions are
  saved under `"texts"` in `config/site.json`. `web/admin/texts.json` is the
  admin page's copy of the built-in texts, and a test keeps it in step;
- close alert issues and republish the website.

There is no server. The page uses the GitHub API with the owner's own
fine-grained token (this repo only; Contents, Actions and Issues: read and
write). On each device the token is set up once and saved encrypted with the
owner's admin password (PBKDF2-SHA256, 600,000 rounds, AES-GCM); afterwards
only the password is needed. The password is never stored, the page locks
after 15 minutes without use, and nothing secret is ever in the repository. It refuses any GitHub account other than
the owner's, and GitHub refuses changes from anyone without write access.
Changes to `config/` don't rebuild the app (`paths-ignore` in `build.yml`).

## Testing the app

**Android:** every push builds an APK. Open the repo's **Actions** tab → latest "Build app" run →
download **wazna-android-apk**, unzip it, copy the `.apk` to an Android phone and open it (allow "install unknown apps").

**Web (any phone, incl. iPhone):** https://wazna.ly (before the domain is connected: https://zaharaaltourki.github.io/zahra/) — published from `main` by the "Publish web version" workflow (one-time setup: Settings → Pages → Source: GitHub Actions; custom domain: Settings → Pages → Custom domain `wazna.ly`). The build reads the Pages settings and uses base path `/` with the custom domain, `/zahra/` without it. The page has a loading screen, Google/Facebook link-preview tags and `og.png`, `robots.txt` and `sitemap.xml`. On iPhone, open it in Safari → Share → Add to Home Screen.

**iPhone app:** the build checks that the iOS version compiles. Installing it on an iPhone requires an
Apple Developer account ($99/year) and TestFlight, or a Mac with Xcode.

## Developing

```bash
flutter pub get
flutter test
flutter run
```

Preview in a browser with demo prices: `flutter run -d chrome --dart-define=DEMO=true`.

## Next

- AI advisor (needs a small backend to keep the API key secret)
- Price alerts and zakat reminder notifications
- Price history charts
