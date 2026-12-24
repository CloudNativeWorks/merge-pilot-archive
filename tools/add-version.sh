#!/usr/bin/env bash
# Adds the version the sibling merge-pilot checkout is at: its Docker package,
# versions.json, docker/latest and this README. Then commit and push.
#   tools/add-version.sh [path of the merge-pilot checkout]
set -euo pipefail
cd "$(dirname "$0")/.."
src="${1:-../merge-pilot}"
v="$(tr -d '[:space:]' < "$src/VERSION")"
"$src/scripts/docker-package.sh" "$PWD/docker"
cp "$src/deploy/docker/README.md" README.md
python3 - "$v" <<'PY'
import datetime, json, os, sys
v, path = sys.argv[1], 'versions.json'
rows = json.load(open(path)) if os.path.exists(path) else []
name = f'docker/merge-pilot-docker-{v}.tar.gz'
date = next((r['date'] for r in rows if r['version'] == v), datetime.date.today().isoformat())
rows = [r for r in rows if r['version'] != v]
rows.append({'version': v, 'date': date, 'file': name, 'size': os.path.getsize(name), 'sha256': open(name + '.sha256').read().split()[0]})
rows.sort(key=lambda r: [int(x) for x in r['version'].split('.')], reverse=True)
json.dump(rows, open(path, 'w'), indent=2); open(path, 'a').write('\n')
open('docker/latest', 'w').write(rows[0]['version'] + '\n')
PY
echo "added $v"
