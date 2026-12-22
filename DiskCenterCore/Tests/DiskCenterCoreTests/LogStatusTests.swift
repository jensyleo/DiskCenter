import Foundation
import Testing
@testable import DiskCenterCore

@Suite struct LogStatusTests {
    private func makeLog(legacy: [String], messages: [String]) throws -> String {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let logger = LoggerService(baseDirectory: dir)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let file = dir.appendingPathComponent("\(formatter.string(from: Date())).log")
        try legacy.map { $0 + "\n" }.joined().write(to: file, atomically: true, encoding: .utf8)
        messages.forEach(logger.log)
        return try String(contentsOf: file, encoding: .utf8)
    }

    @Test func distinguishesIntactLegacyAndBroken() throws {
        let intact = try makeLog(legacy: [], messages: ["a", "b"])
        #expect(LoggerService.status(of: intact) == .intact)
        let legacy = try makeLog(legacy: ["2026-07-11T00:00:00Z old line"], messages: ["a", "b"])
        #expect(LoggerService.status(of: legacy) == .unverifiableStart(lines: 1))
        #expect(LoggerService.status(of: legacy.replacingOccurrences(of: "old", with: "new")) == .broken)
        #expect(LoggerService.status(of: intact.replacingOccurrences(of: " a\n", with: " x\n")) == .broken)
        #expect(LoggerService.status(of: "2026-07-11T00:00:00Z stripped\n") == .unverifiableStart(lines: 1))
    }
}
