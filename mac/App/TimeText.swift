import Foundation

/// Converts between a number of seconds and the text shown to the user.
enum TimeText {
    static let maxSeconds = 24 * 60 * 60 - 1

    /// "24:00" below 100 minutes, "1:40:00" from there up.
    static func format(_ seconds: Int) -> String {
        seconds < 100 * 60
            ? String(format: "%02d:%02d", seconds / 60, seconds % 60)
            : String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
    }

    /// Time past the end, such as "-02:13".
    static func formatOver(_ seconds: Int) -> String { "-" + format(seconds) }

    /// Accepts minutes ("24"), minutes and seconds ("24:30") or hours too ("1:30:00").
    static func parse(_ text: String) -> Int? {
        let parts = text.trimmingCharacters(in: .whitespaces).components(separatedBy: ":")
        let values = parts.compactMap { part in
            part.allSatisfy { $0.isASCII && $0.isNumber } ? Int(part) : nil
        }
        guard values.count == parts.count, values.dropFirst().allSatisfy({ $0 < 60 }),
              values[0] <= maxSeconds else { return nil }

        let total: Int
        switch values.count {
        case 1: total = values[0] * 60
        case 2: total = values[0] * 60 + values[1]
        case 3: total = values[0] * 3600 + values[1] * 60 + values[2]
        default: return nil
        }
        return (1...maxSeconds).contains(total) ? total : nil
    }

    /// Moves to the next multiple of `step`, staying within the allowed range.
    static func nudge(_ seconds: Int, by step: Int, up: Bool) -> Int {
        let next = up ? (seconds / step + 1) * step : ((seconds + step - 1) / step - 1) * step
        return (1...maxSeconds).contains(next) ? next : seconds
    }
}
