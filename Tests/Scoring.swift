import Foundation

@main struct Scoring {
  static func main() throws {
    let photos = [Data([1]), Data([2])]
    let request = Request(photos: photos, modes: Mode.allCases)
    let now = Date()
    func record(_ days: Int = 0, _ history: [Record] = []) -> Record {
      Record.native(
        station: "Bench", comment: "Demo", request: request, history: history, text: [],
        now: Calendar.current.date(byAdding: .day, value: -days, to: now)!)
    }
    func pin(_ i: Int, _ pass: Bool) -> Pin {
      Pin(
        photo: i % 2 + 1, x: Double(i) / 10, y: 0.5, pass: pass, note: pass ? "" : "Missing label")
    }
    func filled(_ days: Int, _ n: Int) -> Record {
      var r = record(days)
      for i in r.final.findings.indices where r.final.findings[i].item != "Sustain" {
        r.final.findings[i].pins = (0..<10).map { pin($0, $0 < n) }
        r.final.findings[i].confirmed = true
      }
      return r
    }
    var r = filled(0, 10)
    precondition(r.final.findings.count == 11 && r.final.grade(.five) == "100%")
    precondition(
      r.final.findings[4].rate == nil && r.final.ready(photos: photos, modes: request.modes))
    r.final.findings[3].pins = (0..<8).map { pin($0, $0 < 5) }
    precondition(r.final.findings[3].rate == 62.5 && r.final.findings[3].impact(4) == 9.375)
    precondition(r.final.percent(.five) == 90.625 && r.final.percent(.three) == 100)
    let encoded = try JSONEncoder().encode(r)
    let restored = try JSONDecoder().decode(Record.self, from: encoded)
    precondition(restored.final.findings == r.final.findings)
    precondition(!r.final.ready(photos: [photos[0]], modes: request.modes))
    r.final.findings[3].pins![7].note = "  "
    precondition(!r.final.ready(photos: photos, modes: request.modes))
    r.final.findings[3].pins = []
    r.final.findings[3].excluded = " "
    precondition(!r.final.ready(photos: photos, modes: request.modes))
    r.final.findings[3].excluded = "No storage visible"
    precondition(
      r.final.ready(photos: photos, modes: request.modes) && r.final.grade(.five) == "100%")
    precondition(filled(0, 0).final.percent(.three) == 0)
    var other = filled(3, 10)
    other.station = "Other"
    let short = [filled(1, 9), filled(2, 8), filled(1, 10), other, filled(0, 10)]
    precondition(record(0, short).final.findings[4].rate == nil)
    let full = record(0, short + [filled(3, 10)])
    precondition(full.final.findings[4].daysPassed == 2)
    let scores = filled(0, 10).trend(.five, [filled(1, 9), filled(1, 7), other, r])
    precondition(scores.count == 1 && scores[0].1 == 80)
    print(
      "PASS 5/8, point recovery, mode separation, persistence, photo and reason checks, N/A, zero, Sustain, comparable trend"
    )
  }
}
