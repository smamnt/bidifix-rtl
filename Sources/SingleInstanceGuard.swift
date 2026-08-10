import AppKit
import Darwin
import Foundation

final class SingleInstanceGuard {
    static let shared = SingleInstanceGuard()
    private var lockFileDescriptor: Int32 = -1

    private init() {}

    func terminateOtherInstancesAndAcquire() -> Bool {
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let bundleID = Bundle.main.bundleIdentifier ?? "app.bidifix.rtl"
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).filter {
            $0.processIdentifier != ownPID && !$0.isTerminated
        }
        if !others.isEmpty {
            DiagnosticLog.shared.write("\(others.count) نمونهٔ قدیمی BidiFix شناسایی شد؛ درخواست خروج ارسال شد")
            others.forEach { $0.terminate() }
            let deadline = Date().addingTimeInterval(4)
            while Date() < deadline, others.contains(where: { !$0.isTerminated }) {
                Thread.sleep(forTimeInterval: 0.1)
            }
        }
        return acquireFileLock()
    }

    private func acquireFileLock() -> Bool {
        let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first!
        let directory = library.appendingPathComponent("Application Support/BidiFix RTL", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let path = directory.appendingPathComponent("instance.lock").path
        let descriptor = Darwin.open(path, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else { return false }
        guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
            Darwin.close(descriptor)
            return false
        }
        lockFileDescriptor = descriptor
        return true
    }

    deinit {
        if lockFileDescriptor >= 0 {
            flock(lockFileDescriptor, LOCK_UN)
            Darwin.close(lockFileDescriptor)
        }
    }
}
