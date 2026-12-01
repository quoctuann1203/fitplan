import Testing

@testable import FitCore

@Test func moduleLoads() {
    #expect(FitCore.version == "0.1.0")
}
