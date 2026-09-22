const fs = require("fs");

const plist = fs.readFileSync(process.argv[2], "utf8");
const entitlements = fs.readFileSync(process.argv[3], "utf8");
const buildScript = fs.readFileSync(process.argv[4], "utf8");
const requiredPurposeStrings = [
  "NSMicrophoneUsageDescription",
  "NSAudioCaptureUsageDescription",
  "NSScreenCaptureUsageDescription",
  "NSCameraUsageDescription"
];

for (const key of requiredPurposeStrings) {
  const pattern = new RegExp(`<key>${key}</key><string>([^<]+)</string>`);
  const match = plist.match(pattern);
  if (!match || match[1].trim().length < 20) {
    throw new Error(`Missing or inadequate protected-resource purpose string: ${key}`);
  }
}

if (!plist.includes("BidiFix صفحه را ضبط نمی‌کند")) {
  throw new Error("Screen-capture purpose string must clarify that BidiFix does not record the screen");
}

for (const entitlement of [
  "com.apple.security.device.audio-input",
  "com.apple.security.device.camera"
]) {
  if (!entitlements.includes(`<key>${entitlement}</key>`)) {
    throw new Error(`Missing protected-resource entitlement: ${entitlement}`);
  }
}

if (!buildScript.includes('--entitlements "$ENTITLEMENTS_FILE"')) {
  throw new Error("Release signing does not embed the protected-resource entitlements");
}

console.log("Protected-resource purpose strings and entitlements: OK");
