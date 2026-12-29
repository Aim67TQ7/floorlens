import Foundation

enum Mode: String, Codable, CaseIterable {
  case five = "5S"
  case three = "3S"
  case cleaning = "Housekeeping"
  case better = "Improvement"
  var details: String {
    switch self {
    case .five: "Sort, set in order, shine, standardize, sustain"
    case .three: "Sort, set in order and shine"
    case .cleaning: "Floors, surfaces and waste"
    case .better: "Access, layout and visual cues"
    }
  }
  var items: [String] {
    switch self {
    case .five: Mode.three.items + ["Standardize", "Sustain"]
    case .three: ["Sort", "Set in order", "Shine"]
    case .cleaning: ["Floors", "Surfaces", "Waste"]
    case .better: ["Access", "Layout", "Visual cues"]
    }
  }
}
struct Request: Codable {
  var photos: [Data]
  var modes: [Mode]
  var items: [String] {
    modes.flatMap(\.items).reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
  }
}
struct Rule: Codable, Equatable {
  let unit: String
  let standard: String
  let fix: String
  init(_ unit: String, _ standard: String, _ fix: String) {
    self.unit = unit
    self.standard = standard
    self.fix = fix
  }
}
let rules = [
  "Sort": Rule(
    "item",
    "Check each item against the task list. Pass only items needed here or in a marked holding area.",
    "Return the extra item to its assigned area or a marked review location."),
  "Set in order": Rule(
    "tool or bin",
    "Each tool or bin must be in its designated position, matching a marker, outline or station layout.",
    "Return the item to its marked home. Add a location marker if one is missing."),
  "Shine": Rule(
    "work zone",
    "Each bench or equipment exterior must be free of visible residue, chips and loose waste.",
    "Follow the station cleaning procedure and recheck the marked area for residue."),
  "Standardize": Rule(
    "storage location",
    "Each bin, shelf position or tool home must have a readable identifier matching the station standard.",
    "Fit or replace the identifier. Verify that it matches the station standard and is readable from the working position."
  ),
  "Floors": Rule(
    "floor section",
    "Each defined floor section must be clear of visible litter, spills and stored items outside marked areas.",
    "Have the marked section cleared under site procedures. Verify the floor is clear in the next photo."
  ),
  "Surfaces": Rule(
    "surface", "Each work surface must be free of visible waste and spills.",
    "Clean the marked surface using site procedures and verify no visible waste or spills remain."),
  "Waste": Rule(
    "waste point",
    "Each waste container must contain its waste below the rim with no adjacent overflow.",
    "Arrange collection and verify the marked container is below the rim with no overflow."),
  "Access": Rule(
    "access point",
    "The approach to each regularly used tool or supply must be visibly unobstructed.",
    "Relocate the obstruction to approved storage. Photograph the cleared approach."),
  "Layout": Rule(
    "material group", "Each material group must be inside its assigned area on the station layout.",
    "Place the group inside its assigned boundary and compare it with the station layout."),
  "Visual cues": Rule(
    "marker",
    "Each required location marker must be present, legible and visible from the work position.",
    "Replace or reposition the marker and verify readability from the normal work position."),
  "Sustain": Rule(
    "audit day",
    "On each of the last three complete prior 5S audit days, all four visual criteria must reach 90% or higher.",
    "Correct the listed weak criteria and record three qualifying days. The next audit uses the latest three complete prior days."
  ),
]
struct Pin: Codable, Equatable, Identifiable {
  var id = UUID()
  let photo: Int
  let x: Double
  let y: Double
  var pass: Bool
  var note: String = ""
  var complete: Bool { pass || !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}
struct Finding: Codable, Equatable {
  var item: String
  var score: Int?
  var evidence: String
  var action: String
  var photo: Int?
  var rule: Rule?
  var pins: [Pin]?
  var excluded: String?
  var confirmed: Bool?

  var daysPassed: Int?
  var rate: Double? {
    guard rule != nil else { return score.map { Double($0) * 20 } }
    guard confirmed == true else { return nil }
    if item == "Sustain" { return daysPassed.map { 100 * Double($0) / 3 } }
    guard let pins, !pins.isEmpty, pins.allSatisfy(\.complete), excluded == nil else { return nil }
    return Double(pins.filter(\.pass).count) * 100 / Double(pins.count)
  }
  var valid: Bool {
    guard confirmed == true, rule != nil else { return false }
    if item == "Sustain" { return daysPassed == nil || (0...3).contains(daysPassed!) }
    if let excluded {
      return (pins ?? []).isEmpty
        && !excluded.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    return rate != nil
  }
  var misses: Int { (pins ?? []).filter { !$0.pass }.count }
  func impact(_ denominator: Int) -> Double {
    guard rate != nil, denominator > 0 else { return 0 }
    return (100 - (rate ?? 100)) / Double(denominator)
  }
}
func number(_ value: Double) -> String {
  value.formatted(.number.precision(.fractionLength(0...2)))
}
struct Review: Codable {
  var findings: [Finding]
  var error: String?
  func assessed(_ mode: Mode) -> [Finding] {
    findings.filter { mode.items.contains($0.item) && $0.rate != nil }
  }
  func percent(_ mode: Mode) -> Double? {
    let values = assessed(mode).compactMap(\.rate)
    return values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
  }
  func grade(_ mode: Mode) -> String { percent(mode).map { number($0) + "%" } ?? "N/A" }
  func ready(photos: [Data], modes: [Mode]) -> Bool {
    guard (1...4).contains(photos.count), !modes.isEmpty,
      findings.map(\.item) == Request(photos: [], modes: modes).items
    else { return false }
    return findings.allSatisfy { f in
      f.valid && f.rule == rules[f.item]
        && (f.pins ?? []).allSatisfy { p in
          (1...photos.count).contains(p.photo) && !photos[p.photo - 1].isEmpty
            && (0...1).contains(p.x) && (0...1).contains(p.y)
        }
    }
  }
}
