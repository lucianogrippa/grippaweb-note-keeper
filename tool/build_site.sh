#!/bin/bash
# Prepares the documentation site in build/site, with the font of the application.
set -euo pipefail
cd "$(dirname "$0")/.."

output=build/site
rm -rf "$output"
mkdir -p "$output/fonts"
cp -r site/. "$output/"
cp assets/fonts/* "$output/fonts/"
echo "Site ready in $output"
