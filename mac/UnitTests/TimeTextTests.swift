import Foundation
import Testing
@testable import CountdownTimer

/// Runs the cases shared with the Windows app.
struct TimeTextTests {
    static func cases(_ kind: String) -> [[String]] {
        let file = URL(fileURLWithPath: #filePath).appendingPathComponent("../../../tests/time-text-cases.txt").standardized
        return try! String(contentsOf: file, encoding: .utf8).split(separator: "\n")
            .map { $0.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) } }
            .filter { $0[0] == kind }
            .map { Array($0.dropFirst()) }
    }

    @Test(arguments: cases("format"))
    func formats(_ line: [String]) { #expect(TimeText.format(Int(line[0])!) == line[1]) }

    @Test(arguments: cases("over"))
    func formatsTimePastTheEnd(_ line: [String]) { #expect(TimeText.formatOver(Int(line[0])!) == line[1]) }

    @Test(arguments: cases("parse"))
    func parses(_ line: [String]) { #expect(TimeText.parse(line[0]) == Int(line[1])!) }

    @Test func ignoresSpacesAroundATime() { #expect(TimeText.parse(" 24:30 ") == 1470) }

    @Test(arguments: cases("reject"))
    func rejects(_ line: [String]) { #expect(TimeText.parse(line[0]) == nil) }

    @Test(arguments: cases("nudge"))
    func nudges(_ line: [String]) {
        #expect(TimeText.nudge(Int(line[0])!, by: Int(line[1])!, up: line[2] == "up") == Int(line[3])!)
    }
}
