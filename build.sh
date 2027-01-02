#!/usr/bin/env bash
# Build the KernelSU module zip into dist/
set -euo pipefail

cd "$(dirname "$0")"

VERSION=$(sed -n 's/^version=v//p' module/module.prop | head -1)
OUT="dist/p26-tablet-mode-v${VERSION}.zip"
mkdir -p dist
rm -f "$OUT"

FILES=("module.prop" "post-fs-data.sh" "boot-completed.sh" "bin/resetprop-rs" "bin/LICENSE-resetprop-rs.txt" "webroot/index.html")

if command -v zip >/dev/null 2>&1; then
  (cd module && zip -q -X -9 "$OLDPWD/$OUT" "${FILES[@]}")
else
  PY=$(command -v python3 || command -v python || true)
  if [ -z "$PY" ]; then
    echo "need zip or python" >&2
    exit 1
  fi
  "$PY" - "$OUT" <<'EOF'
import os, sys, zipfile
out = sys.argv[1]
files = ["module.prop", "post-fs-data.sh", "boot-completed.sh",
                 "bin/resetprop-rs", "bin/LICENSE-resetprop-rs.txt",
                 "webroot/index.html"]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in files:
        p = os.path.join("module", f)
        zi = zipfile.ZipInfo(f)
        zi.compress_type = zipfile.ZIP_DEFLATED
        zi.external_attr = ((0o100755 if (f.endswith(".sh") or f.endswith("resetprop-rs")) else 0o100644) << 16)
        z.writestr(zi, open(p, "rb").read())
EOF
fi

echo "built: $OUT"
