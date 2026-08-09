import Foundation

final class DiagnosticLog {
    static let shared = DiagnosticLog()

    let fileURL: URL
    private let queue = DispatchQueue(label: "app.bidifix.diagnostic-log")
    private let maximumSize = 512 * 1024

    private init() {
        let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first!
        let directory = library.appendingPathComponent("Logs/BidiFix RTL", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("BidiFix.log")
    }

    func write(_ event: String) {
        queue.async {
            self.rotateIfNeeded()
            let formatter = ISO8601DateFormatter()
            let sanitized = event.replacingOccurrences(of: "\n", with: " ")
            let line = "[\(formatter.string(from: Date()))] \(sanitized)\n"
            guard let data = line.data(using: .utf8) else { return }
            if !FileManager.default.fileExists(atPath: self.fileURL.path) {
                FileManager.default.createFile(atPath: self.fileURL.path, contents: data)
                return
            }
            guard let handle = try? FileHandle(forWritingTo: self.fileURL) else { return }
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        }
    }

    func clear() {
        queue.async {
            try? FileManager.default.removeItem(at: self.fileURL)
            self.write("گزارش به درخواست کاربر پاک شد")
        }
    }

    func ensureFileExists() {
        write("فایل گزارش باز شد")
        queue.sync { }
    }

    private func rotateIfNeeded() {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
              let size = attributes[.size] as? NSNumber,
              size.intValue >= maximumSize else { return }
        let previous = fileURL.deletingLastPathComponent().appendingPathComponent("BidiFix.previous.log")
        try? FileManager.default.removeItem(at: previous)
        try? FileManager.default.moveItem(at: fileURL, to: previous)
    }
}
