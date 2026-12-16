#!/usr/bin/env bash
# Give the app's code files a new name for every version, so browsers that
# saved an old copy (Chrome keeps them for hours) load the new one at once.
#   main.dart.js        -> main.<hash>.dart.js   (named in flutter_bootstrap.js)
#   flutter_bootstrap.js -> flutter_bootstrap.js?v=<hash>  (in index.html)
# index.html itself is only kept for ~10 minutes, so new versions arrive fast.
set -euo pipefail
cd "${1:-build/web}"
v=$(sha256sum main.dart.js | cut -c1-12)
mv main.dart.js "main.$v.dart.js"
grep -q '"main.dart.js"' flutter_bootstrap.js
sed -i "s/\"main\.dart\.js\"/\"main.$v.dart.js\"/g" flutter_bootstrap.js
grep -q 'src="flutter_bootstrap.js"' index.html
sed -i "s/src=\"flutter_bootstrap\.js\"/src=\"flutter_bootstrap.js?v=$v\"/" index.html

# Start downloading the app's code and its fonts as soon as index.html
# arrives. Without this they wait for flutter_bootstrap.js, and the fonts
# even wait for the 1 MB main.dart.js to finish: about a second longer.
python3 - "$v" <<'PY'
import json, sys
v = sys.argv[1]
fonts = [f["asset"] for fam in json.load(open("assets/FontManifest.json")) for f in fam["fonts"]]
# flutter_bootstrap.js goes first (it starts the 1.6 MB drawing engine
# download from Google); the rest at low priority so they don't slow it down.
links = [f'  <link rel="preload" href="flutter_bootstrap.js?v={v}" as="script" fetchpriority="high">',
         f'  <link rel="preload" href="main.{v}.dart.js" as="script" fetchpriority="low">',
         '  <link rel="preload" href="assets/FontManifest.json" as="fetch" crossorigin fetchpriority="low">']
links += [f'  <link rel="preload" href="assets/{a}" as="fetch" crossorigin fetchpriority="low">' for a in fonts]
html = open("index.html", encoding="utf8").read()
assert "</head>" in html
open("index.html", "w", encoding="utf8").write(html.replace("</head>", "\n".join(links) + "\n</head>", 1))
PY
echo "Web version $v"
