import Foundation

struct Record: Identifiable, Codable {
  var id = UUID()
  var date = Date()
  var station: String
  var comment: String
  var modes: [Mode]
  var engine: String
  var original: Review
  var final: Review
  var reasons = [String: String]()
  var version = "1.0"
  var recognized: [String]?
  var folder: URL {
    URL.applicationSupportDirectory.appendingPathComponent("Audits").appendingPathComponent(
      id.uuidString)
  }
  func photos() -> [Data] {
    (0..<4).map { (try? Data(contentsOf: folder.appendingPathComponent("\($0).jpg"))) ?? Data() }
  }
  func save(_ photos: [Data]) throws {
    if version == "2.0" && !final.ready(photos: photos, modes: modes) {
      throw NSError(
        domain: "FloorLens", code: 1,
        userInfo: [
          NSLocalizedDescriptionKey: "Check every criterion and its photo evidence before saving."
        ])
    }
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    for (i, data) in photos.enumerated() {
      try data.write(
        to: folder.appendingPathComponent("\(i).jpg"), options: [.atomic, .completeFileProtection])
    }
    try JSONEncoder().encode(self).write(
      to: folder.appendingPathComponent("report.json"), options: [.atomic, .completeFileProtection])
  }
  static func load() -> [Record] {
    let dirs = try? FileManager.default.contentsOfDirectory(
      at: URL.applicationSupportDirectory.appendingPathComponent("Audits"),
      includingPropertiesForKeys: nil)
    return (dirs ?? []).compactMap {
      try? JSONDecoder().decode(
        Record.self, from: Data(contentsOf: $0.appendingPathComponent("report.json")))
    }.sorted { $0.date > $1.date }
  }
  func trend(_ mode: Mode, _ records: [Record]) -> [(Date, Double)] {
    func scored(_ r: Record) -> [Finding] {
      r.final.findings.filter { mode.items.contains($0.item) && $0.rate != nil }
    }
    let keys = Set(scored(self).map(\.item))
    guard !keys.isEmpty else { return [] }
    let matches = records.filter {
      $0.version == version && $0.engine == engine
        && $0.station.caseInsensitiveCompare(station) == .orderedSame
        && $0.date <= date && $0.modes.contains(mode) && Set(scored($0).map(\.item)) == keys
    }
    return Dictionary(grouping: matches, by: { Calendar.current.startOfDay(for: $0.date) }).map {
      day, group in
      let total = group.flatMap(scored).compactMap(\.rate).reduce(0, +)
      return (day, total / Double(keys.count * group.count))
    }.sorted { $0.0 < $1.0 }
  }
}

extension Record {
  static func native(
    station: String, comment: String, request: Request, history: [Record], text: [String],
    now: Date = Date()
  ) -> Record {
    let findings = request.items.map { item -> Finding in
      let rule = rules[item]!
      var f = Finding(
        item: item, evidence: "", action: rule.fix, rule: rule, pins: [], confirmed: false)
      if item == "Sustain" {
        let cal = Calendar.current
        let prior = history.filter { r in
          r.station.caseInsensitiveCompare(station) == .orderedSame && r.version == "2.0"
            && r.modes.contains(.five) && r.date < cal.startOfDay(for: now)
            && r.final.assessed(.five).filter { $0.item != "Sustain" }.count == 4
        }.sorted { $0.date > $1.date }
        var seen = Set<Date>()
        let days = prior.filter { seen.insert(cal.startOfDay(for: $0.date)).inserted }.prefix(3)
        var passed = 0
        var lines = [String]()
        for day in days {
          let gaps = day.final.assessed(.five).filter { $0.item != "Sustain" && $0.rate! < 90 }.map
          { $0.item + " " + number($0.rate!) + "%" }
          if gaps.isEmpty { passed += 1 }
          lines.append(
            day.date.formatted(date: .abbreviated, time: .shortened) + " • "
              + (gaps.isEmpty ? "Met target" : gaps.joined(separator: ", ")))
        }
        if days.count == 3 {
          f.daysPassed = passed
        } else {
          lines.append("Need \(3-days.count) more complete prior audit day(s). No deduction.")
        }
        f.evidence = lines.joined(separator: "\n")
        f.confirmed = true
      }
      return f
    }
    let review = Review(findings: findings)
    return Record(
      date: now, station: station, comment: comment, modes: request.modes, engine: "FloorLens",
      original: review, final: review, version: "2.0", recognized: text)
  }
}
