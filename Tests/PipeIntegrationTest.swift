import Foundation

@main
struct PipeIntegrationTest {
    static func main() {
        guard CommandLine.arguments.count == 2 else {
            fputs("missing fake browser path\n", stderr)
            exit(2)
        }
        let activated = DispatchSemaphore(value: 0)
        let activationLock = NSLock()
        var activationCount = 0
        let controller = CDPPipeController(
            vazirmatnEnabled: true,
            fontData: Data("test-font".utf8),
            startupGraceSeconds: 0,
            readinessStableSeconds: 0
        )
        controller.onActivation = {
            activationLock.lock()
            activationCount += 1
            activationLock.unlock()
            activated.signal()
        }
        controller.onError = { error in fputs("pipe error: \(error)\n", stderr) }
        do {
            try controller.launch(executablePath: CommandLine.arguments[1])
        } catch {
            fputs("launch error: \(error)\n", stderr)
            exit(3)
        }
        guard activated.wait(timeout: .now() + 5) == .success,
              activated.wait(timeout: .now() + 5) == .success else {
            fputs("multi-window injection handshake timed out\n", stderr)
            exit(4)
        }
        Thread.sleep(forTimeInterval: 0.4)
        activationLock.lock()
        let finalActivationCount = activationCount
        activationLock.unlock()
        guard finalActivationCount == 2 else {
            fputs("expected two independent window injections, got \(finalActivationCount)\n", stderr)
            exit(5)
        }
        controller.close()
        print("Private pipe integration: OK")
    }
}
