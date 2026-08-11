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
  "نسخهٔ نصب‌شده",
  "localizedVersion",
  "openChatGPTNormallyThenReconnect",
  "connectionCandidateSince",
  "timeIntervalSince(firstSeen) >= 18",
  "timeInterval: 1.5",
  "deadline: .now() + 2.0"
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
if (!appDelegate.includes("NSWorkspace.shared.openApplication")) {
  throw new Error("A cold ChatGPT start must be warmed through LaunchServices before pipe relaunch");
}
if (appDelegate.includes("forceTerminate()")) {
  throw new Error("BidiFix must not force-terminate ChatGPT");
}

console.log("Automatic activation regressions: OK");
