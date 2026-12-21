import Foundation

/// A timer found in a step, such as "10–15 minutes".
struct StepTimer: Hashable {
    /// For a range this is the shorter time, so the cook checks early.
    let seconds: Int
    /// What the button shows, such as "10–15 min".
    let title: String
}

/// One cooking step, split into the parts Cook Mode shows and reads aloud.
struct CookingStep: Hashable {
    let title: String?
    let detail: String
    let timers: [StepTimer]

    init(_ text: String) {
        // "Heat the oil: Pour vegetable oil…" becomes a title and a detail.
        let parts = text.split(separator: ":", maxSplits: 1).map {
            $0.trimmingCharacters(in: .whitespaces)
        }
        if parts.count == 2, parts[0].count <= 40, !parts[1].isEmpty {
            title = parts[0]
            detail = parts[1]
        } else {
            title = nil
            detail = text
        }
        timers = Self.timers(in: text)
    }

    /// Text for the voice, with "10–15" read as "10 to 15".
    var spokenText: String {
        [title, detail]
            .compactMap { $0 }
            .joined(separator: ". ")
            .replacing(#/(\d)\s*[–-]\s*(\d)/#) { "\($0.1) to \($0.2)" }
    }

    private static func timers(in text: String) -> [StepTimer] {
        let pattern = #/(\d+)(?:\s*[–-]\s*(\d+))?\s*(hour|minute|min|second)s?\b/#.ignoresCase()
        var found: [StepTimer] = []
        for match in text.matches(of: pattern) {
            guard let amount = Int(match.1) else { continue }
            let (unit, scale) = switch match.3.lowercased() {
            case "hour": ("hr", 3600)
            case "second": ("sec", 1)
            default: ("min", 60)
            }
            let range = match.2.map { "\(amount)–\($0)" } ?? "\(amount)"
            let timer = StepTimer(seconds: amount * scale, title: "\(range) \(unit)")
            if amount > 0, !found.contains(timer) { found.append(timer) }
        }
        return found
    }
}

/// What the cook can say in Hands-Free mode.
enum VoiceCommand: Equatable {
    case next, back, repeatStep, startTimer, stopTimer

    /// Looks only at the last few words, so older talk is ignored.
    init?(heard transcript: String) {
        let words = transcript.lowercased()
            .split { !$0.isLetter }
            .suffix(3)
            .map(String.init)
        guard let last = words.last else { return nil }

        if last == "timer" || last == "timers" {
            if words.contains("start") || words.contains("set") {
                self = .startTimer
            } else if words.contains("stop") || words.contains("cancel") {
                self = .stopTimer
            } else {
                return nil
            }
            return
        }
        switch last {
        case "next", "continue": self = .next
        case "back", "previous": self = .back
        case "repeat", "again": self = .repeatStep
        default: return nil
        }
    }
}
