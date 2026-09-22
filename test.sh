#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h}"
TEST_DIR="$PROJECT_DIR/build/tests"
TEST_ARCH="$(uname -m)"
if [[ "$TEST_ARCH" != "arm64" && "$TEST_ARCH" != "x86_64" ]]; then
  echo "Unsupported test architecture: $TEST_ARCH" >&2
  exit 1
fi
mkdir -p "$TEST_DIR"

clang -arch "$TEST_ARCH" -mmacosx-version-min=14.0 -O2 \
  "$PROJECT_DIR/Tests/FakeChrome.c" \
  -o "$TEST_DIR/FakeChrome"

clang -arch "$TEST_ARCH" -mmacosx-version-min=14.0 -O2 -c \
  "$PROJECT_DIR/Native/PipeLauncher.c" \
  -o "$TEST_DIR/PipeLauncher.o"

swiftc -parse-as-library -O -target "$TEST_ARCH-apple-macos14.0" \
  -module-cache-path /private/tmp/bidifix-test-module-cache \
  -import-objc-header "$PROJECT_DIR/Native/PipeLauncher.h" \
  "$PROJECT_DIR/Sources/DirectionScript.swift" \
  "$PROJECT_DIR/Sources/DiagnosticLog.swift" \
  "$PROJECT_DIR/Sources/CDPPipeController.swift" \
  "$PROJECT_DIR/Tests/PipeIntegrationTest.swift" \
  "$TEST_DIR/PipeLauncher.o" \
  -o "$TEST_DIR/PipeIntegrationTest"

"$TEST_DIR/PipeIntegrationTest" "$TEST_DIR/FakeChrome"

node -e 'const fs=require("fs"); const text=fs.readFileSync(process.argv[1],"utf8"); const match=text.match(/#\"\"\"\n([\s\S]*?)\n\"\"\"#/); if(!match) throw new Error("script not found"); new Function(match[1]); console.log("Injected JavaScript syntax: OK");' "$PROJECT_DIR/Sources/DirectionScript.swift"

node "$PROJECT_DIR/Tests/DirectionRegressionTest.js" "$PROJECT_DIR/Sources/DirectionScript.swift"
node "$PROJECT_DIR/Tests/AutoLaunchRegressionTest.js" "$PROJECT_DIR/Sources/AppDelegate.swift" "$PROJECT_DIR/build-release.sh"
node "$PROJECT_DIR/Tests/AppIconRegressionTest.js" "$PROJECT_DIR/Info.plist" "$PROJECT_DIR/build-release.sh" "$PROJECT_DIR/Assets/AppIcon.icns" "$PROJECT_DIR/Assets/bidifix-rtl-app-icon-1024.png"
node "$PROJECT_DIR/Tests/ProtectedResourcesRegressionTest.js" "$PROJECT_DIR/Info.plist" "$PROJECT_DIR/BidiFix.entitlements" "$PROJECT_DIR/build-release.sh"
node "$PROJECT_DIR/Tests/FontRegressionTest.js" "$PROJECT_DIR/Sources/DirectionScript.swift" "$PROJECT_DIR/Sources/AppDelegate.swift" "$PROJECT_DIR/Sources/CDPPipeController.swift" "$PROJECT_DIR/build-release.sh" "$PROJECT_DIR/Assets/Fonts/Vazirmatn-Regular.woff2" "$PROJECT_DIR/Assets/Fonts/Vazirmatn-OFL.txt"
node "$PROJECT_DIR/Tests/DiagnosticsRegressionTest.js" "$PROJECT_DIR/Sources/DiagnosticLog.swift" "$PROJECT_DIR/Sources/AppDelegate.swift" "$PROJECT_DIR/Sources/DirectionScript.swift" "$PROJECT_DIR/Sources/CDPPipeController.swift" "$PROJECT_DIR/build-release.sh"
node "$PROJECT_DIR/Tests/SingleInstanceRegressionTest.js" "$PROJECT_DIR/Sources/SingleInstanceGuard.swift" "$PROJECT_DIR/Sources/AppDelegate.swift" "$PROJECT_DIR/build-release.sh"
