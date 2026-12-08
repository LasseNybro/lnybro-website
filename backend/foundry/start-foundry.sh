#!/bin/sh
# Starts Foundry from /opt/foundry/app. Run by foundry.service.
# Newer Node.js builds of Foundry put main.js at the top of the zip; older ones under resources/app/.
set -eu

app=/opt/foundry/app
if [ -f "$app/main.js" ]; then
  main="$app/main.js"
elif [ -f "$app/resources/app/main.js" ]; then
  main="$app/resources/app/main.js"
else
  echo "Foundry is not installed in $app. Run /opt/foundry/bin/install-foundry.sh first." >&2
  exit 1
fi

exec /usr/bin/node "$main" --dataPath=/opt/foundry/data
