const fs = require("fs");

const appDelegate = fs.readFileSync(process.argv[2], "utf8");
const buildScript = fs.readFileSync(process.argv[3], "utf8");

const requiredAppPatterns = [
  "import ServiceManagement",
  "SMAppService.mainApp",
  "NSWorkspace.didLaunchApplicationNotification",
  "application.bundleIdentifier == chatGPTBundleID",
  "منتظر اجرای ChatGPT",
  "offerLaunchAtLoginOnce()",
  "toggleLaunchAtLogin",
  "startConnectionMonitor()",
  "connectionMonitorTick",
  "attemptAutomaticConnection",
  "automaticRecoveryHistory",
  "forceTerminate()",
  "نسخهٔ نصب‌شده",
  "localizedVersion"
];

for (const pattern of requiredAppPatterns) {
  if (!appDelegate.includes(pattern)) throw new Error(`Automatic activation contract missing: ${pattern}`);
}

if (!buildScript.includes("-framework ServiceManagement")) {
  throw new Error("ServiceManagement framework is not linked");
}

const emptyLaunchBranch = /if running\.isEmpty \{[\s\S]*?منتظر اجرای ChatGPT[\s\S]*?return[\s\S]*?\}/;
if (!emptyLaunchBranch.test(appDelegate)) {
  throw new Error("Login launch must wait instead of opening ChatGPT automatically");
}

if (!appDelegate.includes("automaticRecoveryHistory.count < 3") || !appDelegate.includes("addingTimeInterval(-300)")) {
  throw new Error("Automatic pipe recovery must remain bounded");
}

console.log("Automatic activation regressions: OK");
