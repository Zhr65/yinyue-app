import Foundation

@MainActor
func runTests() {
    CoreTests.runAll()
    exit(CoreTests.failed > 0 ? 1 : 0)
}
Task { await runTests() }
RunLoop.main.run()
