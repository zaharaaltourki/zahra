# وزنة (Wazna) — Gold prices for Libya

A simple Arabic app (Android and iPhone) that helps people in Libya who don't know much about gold:

- **Prices:** price per gram in Libyan dinars for 24, 22, 21, 18 and 14 karat, silver 999 and 925, and the English gold lira.
- **Valuation (التقدير):** weight + karat + workmanship → fair buy price and approximate sell price.
- **Zakat calculator:** nisab check, 2.5% amount, and the hawl (lunar year) due date.
- **Hallmark check (التحقق من الدمغة):** what the stamp numbers mean and how to spot plated gold.
- **Look, from Libyan culture:** colours of the burgundy, black, white and gold woven Libyan fabric. A burgundy header with a woven band underneath (checkered teeth, black diamonds with gold eyes, hourglasses), the main gold price in an arch like a Tripoli medina door with gold-and-black square studs, Ghadames triangle dividers, and Ruqaa lettering for the name and titles. **Light and dark mode:** Settings → Appearance (follow the phone, light or dark). Bottom tabs: Prices · Valuation · Zakat · More.
- **Learn:** short beginner lessons.
- **Settings:** language (العربية / English — also a one-tap button on the home screen), override the dollar rate.


## How prices are calculated

```
LYD per gram (24k) = gold ounce in USD ÷ 31.1035 × black-market USD→LYD rate
LYD per gram (21k) = 24k price × 21/24
```

- Gold and silver ounce prices: [gold-api.com](https://gold-api.com) (free, no key).
- Black-market dollar rate: the public Telegram channel **سعر الدولار في ليبيا** ([t.me/dollar_ly](https://t.me/dollar_ly)).
  The GitHub Action `Update dollar rate` reads the newest post every 2 hours and commits the cash dollar rate to
  `config/rates.json`; every phone picks it up on its next refresh. Users can also type their own rate in Settings.
  The action only runs once this code is on the `main` branch. Run it by hand from the Actions tab to test it.

## Testing the app

**Android:** every push builds an APK. Open the repo's **Actions** tab → latest "Build app" run →
download **wazna-android-apk**, unzip it, copy the `.apk` to an Android phone and open it (allow "install unknown apps").

**Web (any phone, incl. iPhone):** https://zaharaaltourki.github.io/zahra/ — published from `main` by the "Publish web version" workflow (one-time setup: Settings → Pages → Source: GitHub Actions). On iPhone, open it in Safari → Share → Add to Home Screen.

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
