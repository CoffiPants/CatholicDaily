#!/usr/bin/env bash
# Download the public-domain source texts, then normalize them.
set -euo pipefail

cd "$(dirname "$0")"
mkdir -p sources

curl -sSL -o sources/douay_rheims.json \
  "https://raw.githubusercontent.com/digitalhydra/Bible-DouayRheims/master/EntireBible-DR.json"
curl -sSL -o sources/polugdanska.json \
  "https://api.getbible.net/v2/polugdanska.json"
curl -sSL -o sources/ukrogienko.json \
  "https://api.getbible.net/v2/ukrogienko.json"

python3 build_scripture.py
