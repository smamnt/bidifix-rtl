const fs = require("fs");

const [loggerPath, appDelegatePath, directionPath, controllerPath, buildPath] = process.argv.slice(2);
const logger = fs.readFileSync(loggerPath, "utf8");
const appDelegate = fs.readFileSync(appDelegatePath, "utf8");
const direction = fs.readFileSync(directionPath, "utf8");
const controller = fs.readFileSync(controllerPath, "utf8");
const build = fs.readFileSync(buildPath, "utf8");

for (const pattern of [".libraryDirectory", "Logs/BidiFix RTL", "maximumSize", "rotateIfNeeded", "func clear()"] ) {
  if (!logger.includes(pattern)) throw new Error(`Diagnostic log contract missing: ${pattern}`);
}
for (const pattern of ["نمایش گزارش خطاها", "پاک‌کردن گزارش‌ها", "userInterfaceLayoutDirection = .rightToLeft", "DiagnosticLog.shared.write"] ) {
  if (!appDelegate.includes(pattern)) throw new Error(`Diagnostic menu contract missing: ${pattern}`);
}
for (const pattern of ["installationComplete", "__bidiFixFinishFontTransfer", "window.__bidiFixVersion = VERSION"] ) {
  if (!direction.includes(pattern)) throw new Error(`Complete-install contract missing: ${pattern}`);
}
for (const pattern of ["startupGraceSeconds", "readinessStableSeconds", "geometricPlaceholderCount", "[role='status'] [aria-hidden='true']"] ) {
  if (!controller.includes(pattern)) {
    throw new Error(`Safe startup gate missing: ${pattern}`);
  }
}
for (const pattern of ["مرحلهٔ ۱/۳", "مرحلهٔ ۲/۳ فونت", "مرحلهٔ ۳/۳", "Heartbeat رابط", "pollDiagnosticsLocked", "if poll == 1", "triggerInitialRefreshLocked"] ) {
  if (!controller.includes(pattern)) throw new Error(`Detailed renderer diagnostics missing: ${pattern}`);
}
for (const pattern of ["__bidiFixDiagnosticsSnapshot", "mutationCallbacks", "lastCandidateCount", "lastCollectionMs", "maxBatchMs"] ) {
  if (!direction.includes(pattern)) throw new Error(`Privacy-safe JavaScript diagnostics missing: ${pattern}`);
}
if (!build.includes("Sources/DiagnosticLog.swift")) throw new Error("Release build omits DiagnosticLog.swift");
if (logger.includes("prompt") || logger.includes("conversation")) throw new Error("Diagnostic logger must not handle conversation text");

console.log("Diagnostics and RTL menu regressions: OK");
