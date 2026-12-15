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
echo "Web version $v"
