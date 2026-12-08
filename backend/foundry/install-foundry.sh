#!/bin/sh
# Installs or updates Foundry from a licensed download link, then starts it.
#
# Usage (as root, on the server):
#   /opt/foundry/bin/install-foundry.sh '<timed download URL>'
#
# Get the URL from foundryvtt.com > your profile > Purchased Licenses: choose the "Node.js"
# operating system and copy the "Timed URL". The link expires after a few minutes.
# The world data in /opt/foundry/data is not touched.
set -eu

url=${1:?"Usage: $0 '<timed download URL>'"}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "Downloading Foundry..."
curl -fL --retry 3 -o "$tmp/foundry.zip" "$url"

echo "Unpacking..."
mkdir "$tmp/app"
unzip -q "$tmp/foundry.zip" -d "$tmp/app"

systemctl stop foundry.service || true

rm -rf /opt/foundry/app.previous
if [ -d /opt/foundry/app ]; then
  mv /opt/foundry/app /opt/foundry/app.previous
fi
mv "$tmp/app" /opt/foundry/app
chown -R foundry:foundry /opt/foundry/app

systemctl start foundry.service
echo "Foundry installed and started. The previous version, if any, is in /opt/foundry/app.previous."
