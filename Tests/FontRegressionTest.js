const fs = require("fs");

const [directionPath, appDelegatePath, controllerPath, buildPath, fontPath, licensePath] = process.argv.slice(2);
const direction = fs.readFileSync(directionPath, "utf8");
const appDelegate = fs.readFileSync(appDelegatePath, "utf8");
const controller = fs.readFileSync(controllerPath, "utf8");
const build = fs.readFileSync(buildPath, "utf8");
const font = fs.readFileSync(fontPath);
const license = fs.readFileSync(licensePath, "utf8");

for (const pattern of ["__bidiFixSetFont", "__bidiFixFontStatus", "__bidiFixBeginFontTransfer", "__bidiFixAppendFontChunk", "__bidiFixFinishFontTransfer", 'font-family: "Vazirmatn"', "data-bidifix-font", "fontConfigurationSource", "new FontFace", "decodeFontData", "document.fonts.add", "computedFamily"]) {
  if (!direction.includes(pattern)) throw new Error(`Font injection contract missing: ${pattern}`);
}
if (!direction.includes("decodeFontData(fontDataURL)")) {
  throw new Error("Local binary font loading must remain available");
}
if (direction.includes('src: url("${dataURL}")') || direction.includes('body * {')) {
  throw new Error("The renderer-freezing Base64 CSS fallback or universal font selector returned");
}
for (const pattern of ["BidiFixUseVazirmatn", "toggleVazirmatn", "استفاده از فونت وزیرمتن", "register(defaults:"]) {
  if (!appDelegate.includes(pattern)) throw new Error(`Font preference contract missing: ${pattern}`);
}
for (const pattern of ["setVazirmatnEnabled", "sessionsByTargetID", "refreshAttachedTargetsLocked", "scheduleFontStatusCheckLocked", "onFontStatus", "fontChunkSize", "evaluateSequenceLocked", "exceptionDetails", "Page.loadEventFired", "evaluateDirectionLocked", "onActivationError", "fontStatuses", "recordFontStatusLocked", "font runtime is unavailable", "scheduleActivationWhenReadyLocked", "activateWhenReadyLocked", "document.readyState", "booleanResult"]) {
  if (!controller.includes(pattern)) throw new Error(`Live renderer update contract missing: ${pattern}`);
}
for (const pattern of ["injectedSessions", "document.visibilityState", "window.innerWidth >= 700", "#prompt-textarea", "getClientRects", "animate-pulse"]) {
  if (!controller.includes(pattern)) throw new Error(`Window renderer readiness contract missing: ${pattern}`);
}
if (controller.includes("primarySessionID")) {
  throw new Error("A single-primary renderer lock prevents Vazirmatn from reaching new ChatGPT windows");
}
if (controller.includes("Page.addScriptToEvaluateOnNewDocument")) {
  throw new Error("BidiFix must not inject into ChatGPT bootstrap documents");
}
for (const asset of ["Vazirmatn-Regular.woff2", "Vazirmatn-OFL.txt"]) {
  if (!build.includes(asset)) throw new Error(`Release build omits font asset: ${asset}`);
}
if (font.length < 50_000 || font.subarray(0, 4).toString("ascii") !== "wOF2") {
  throw new Error("Bundled Vazirmatn file is not a valid WOFF2 asset");
}
if (!license.includes("SIL OPEN FONT LICENSE Version 1.1")) {
  throw new Error("Vazirmatn OFL license is missing");
}

console.log("Vazirmatn regression tests: OK");
