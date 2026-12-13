#!/usr/bin/env bash
set -euo pipefail
# Accept explicit roots or use the default Claude Code user installation.
plugin_root() {
  python3 - "$1" <<'PYTHON'
import json, sys
from pathlib import Path

index = Path.home() / ".claude/plugins/installed_plugins.json"
if index.is_file():
    plugins = json.loads(index.read_text())["plugins"]
    for channel in ("meerkatia", "kooeric"):
        for plugin in plugins.get(f"{sys.argv[1]}@{channel}", []):
            if plugin["scope"] == "user" and Path(plugin["installPath"]).is_dir():
                print(plugin["installPath"])
                sys.exit(0)
    raise SystemExit(f"Install {sys.argv[1]}@meerkatia in user scope or pass both plugin paths.")

else:
    raise SystemExit("Pass both plugin paths. See _demo/README.md.")
PYTHON
}
if [ "$#" -eq 0 ]; then
  a=$(plugin_root arche)
  g=$(plugin_root guardmeerkat)
  set -- "$a" "$g"
fi
arche=$(cd "${1:?provide arche plugin root}" && pwd)
guard=$(cd "${2:?provide guardmeerkat plugin root}" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
for tool in python3 arsenal fons; do command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }; done
work=$(mktemp -d)
echo "Demo files: $work"
cp -R "$here/orders" "$work/"
cd "$work/orders"
python3 -B "$arche/skills/arche/scripts/arche.py" . --out "$work/map" --lang en
test -s "$work/map/report.html"
arsenal init csv-cleanup --dest "$work/pipeline"
cd "$work/pipeline"
arsenal check
fons add sales ./input/sample.csv --project
query=$(cat "$work/orders/sales.sql")
fons sql "$query" --format csv > "$work/before.csv"
fons rm sales --project
for run in 1 2; do
  arsenal run
  if [ "$run" = 1 ]; then
    fons add sales './data/clean/*.parquet' --project
  fi
  fons sql "$query" --format csv > "$work/after-$run.csv"
done
cd "$work/orders"
python3 report.py < "$work/after-2.csv"
python3 - "$work" <<'PY'
import csv, sys
from decimal import Decimal
from pathlib import Path

for name, count, amount in [('before', 4, '176.49'), ('after-1', 3, '159.49'), ('after-2', 3, '159.49')]:
    with (Path(sys.argv[1]) / (name + '.csv')).open() as f:
        row, = csv.DictReader(f)
    print(name, row)
    if int(row['orders']) != count or Decimal(row['revenue']) != Decimal(amount):
        raise SystemExit('Unexpected sample totals. Check the csv-cleanup fixture.')
PY
python3 "$guard/skills/guardmeerkat/scripts/scan.py" . --html "$work/review.html"
