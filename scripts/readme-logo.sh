#!/bin/bash
# Render GitHub theme variants around the unchanged 2x icon from the app bundle.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
iconutil -c iconset build/Moyu.app/Contents/Resources/Moyu.icns -o "$work/Moyu.iconset"
icon=$(base64 < "$work/Moyu.iconset/icon_128x128@2x.png" | tr -d '\n')
for theme in light dark; do
  edge="#003d43"; opacity=".14"; shade=""
  if [[ $theme == dark ]]; then
    edge="#c3fff3"; opacity=".27"
    shade='<rect width="96" height="96" fill="url(#night)"/>'
  fi
  cat > "Art/logo-$theme.svg" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 96 96" width="96" height="96">
  <title>Moyu</title>
  <defs>
    <clipPath id="mask"><rect width="96" height="96" rx="21"/></clipPath>
    <radialGradient id="night" cx="0" cy="0" r="1">
      <stop stop-color="#031924" stop-opacity=".64"/>
      <stop offset=".65" stop-color="#031924" stop-opacity="0"/>
      <stop offset="1" stop-color="#031924" stop-opacity=".18"/>
    </radialGradient>
  </defs>
  <g clip-path="url(#mask)">
    <image width="96" height="96" xlink:href="data:image/png;base64,$icon"/>
$shade
  </g>
  <rect x=".5" y=".5" width="95" height="95" rx="20.5" fill="none" stroke="$edge" stroke-opacity="$opacity"/>
</svg>
SVG
done
