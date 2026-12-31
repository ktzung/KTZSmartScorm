#!/usr/bin/env bash
# Build KTZSmartScorm in-browser studio for GitHub Pages (/KTZSmartScorm/).
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
out="${1:-$root/target/gh-pages}"
target="${CARGO_TARGET_DIR:-$root/target}"
export PATH="$HOME/.cargo/bin:$PATH"
DX="$HOME/.cargo/bin/dx"

rm -rf "$target/dx/scormcraft-player-web/release/web/public" "$target/dx/scormcraft-studio/release/web/public"
(cd "$root/apps/player-web" && "$DX" build --platform web --profile player --debug-symbols false --locked)
(cd "$root/apps/studio" && SCORMCRAFT_BASE_PATH="/KTZSmartScorm" "$DX" build --platform web --profile try --debug-symbols false --features try --base-path KTZSmartScorm --locked)

rm -rf "$out" && mkdir -p "$out/player"
cp -R "$target/dx/scormcraft-studio/release/web/public/." "$out/"
cp "$root/apps/studio/try/sw.js" "$out/sw.js"
touch "$out/.nojekyll"

python3 - "$out/index.html" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p).read()
s = re.sub(
    r"<title>.*?</title>",
    "<title>KTZSmartScorm — eLearning Authoring Studio</title>\n        <meta name=\"description\" content=\"KTZSmartScorm, the free eLearning authoring studio running in your browser.\">",
    s,
    count=1,
    flags=re.S,
)
s = s.replace(
    '<div id="main"></div>',
    '<p class="try-loading" style="font:16px system-ui,sans-serif;color:#555;text-align:center;margin-top:30vh">Loading KTZSmartScorm…</p>\n        <style>body:has(#main:not(:empty)) .try-loading{display:none}</style>\n        <div id="main"></div>',
    1,
)
open(p, "w").write(s)
PY

cp "$out/index.html" "$out/404.html"
cp -R "$target/dx/scormcraft-player-web/release/web/public/." "$out/player/"
(cd "$out/player" && find . -type f ! -name '.*' ! -name files.json | sed 's|^\./||' | sort | python3 -c 'import json,sys; print(json.dumps([l.strip() for l in sys.stdin if l.strip()]))' > files.json)
[ -f "$out/player/index.html" ] || { echo "no player index.html"; exit 1; }
echo "Built KTZSmartScorm GitHub Pages site at $out"
