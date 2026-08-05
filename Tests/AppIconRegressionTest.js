const fs = require("fs");

const [plistPath, buildScriptPath, icnsPath, sourcePngPath] = process.argv.slice(2);
const plist = fs.readFileSync(plistPath, "utf8");
const buildScript = fs.readFileSync(buildScriptPath, "utf8");

if (!plist.includes("<key>CFBundleIconFile</key><string>AppIcon</string>")) {
  throw new Error("Info.plist does not declare AppIcon");
}

if (!buildScript.includes('Assets/AppIcon.icns')) {
  throw new Error("Release build does not copy AppIcon.icns");
}

for (const assetPath of [icnsPath, sourcePngPath]) {
  const stat = fs.statSync(assetPath);
  if (!stat.isFile() || stat.size < 1024) {
    throw new Error(`Icon asset is missing or unexpectedly small: ${assetPath}`);
  }
}

console.log("App icon regression tests: OK");
