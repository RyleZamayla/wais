#!/bin/bash
# Renders the iOS widget views to PNG files: tool/render_ios_widgets.sh <output-dir>
set -e
cd "$(dirname "$0")/.."
out="${1:-store_screenshots/ios/widgets}"; mkdir -p "$out"
bin="$(mktemp -d)/render"
swiftc -parse-as-library -o "$bin" ios/WaisWidgets/WaisWidgetViews.swift tool/render_ios_widgets.swift -framework SwiftUI -framework AppKit
"$bin" "$out"
echo "rendered to $out"
