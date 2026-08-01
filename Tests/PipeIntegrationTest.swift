import Foundation

@main
struct PipeIntegrationTest {
    static func main() {
        guard CommandLine.arguments.count == 2 else {
            fputs("missing fake browser path\n", stderr)
            exit(2)
        }
        let activated = DispatchSemaphore(value: 0)
        let controller = CDPPipeController()
        controller.onActivation = { activated.signal() }
        controller.onError = { error in fputs("pipe error: \(error)\n", stderr) }
        do {
            try controller.launch(executablePath: CommandLine.arguments[1])
        } catch {
            fputs("launch error: \(error)\n", stderr)
            exit(3)
        }
        guard activated.wait(timeout: .now() + 5) == .success else {
            fputs("injection handshake timed out\n", stderr)
            exit(4)
        }
        controller.close()
        print("Private pipe integration: OK")
    }
}
