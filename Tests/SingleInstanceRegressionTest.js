const fs = require("fs");

const guard = fs.readFileSync(process.argv[2], "utf8");
const appDelegate = fs.readFileSync(process.argv[3], "utf8");
const build = fs.readFileSync(process.argv[4], "utf8");

for (const pattern of ["terminateOtherInstancesAndAcquire", "runningApplications", "processIdentifier != ownPID", "flock", "LOCK_EX | LOCK_NB", "instance.lock"]) {
  if (!guard.includes(pattern)) throw new Error(`Single-instance contract missing: ${pattern}`);
}
for (const pattern of ["recoverySuppressed", "اتصال قطع شد؛ راه‌اندازی دوباره را بزنید", "manualConnectionPending = false"]) {
  if (!appDelegate.includes(pattern)) throw new Error(`Restart-loop prevention missing: ${pattern}`);
}
if (!build.includes("Sources/SingleInstanceGuard.swift")) throw new Error("Release build omits SingleInstanceGuard.swift");

console.log("Single-instance and restart-loop regressions: OK");
