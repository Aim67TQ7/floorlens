import SwiftUI

struct History: View {
  @Binding var records: [Record]
  var repeatStation: (String) -> Void
  @Environment(\.dismiss) var dismiss
  @State var search = ""
  var body: some View {
    NavigationStack {
      List {
        ForEach(
          records.filter { search.isEmpty || $0.station.localizedCaseInsensitiveContains(search) }
        ) { r in
          NavigationLink {
            Report(record: r, photos: r.photos(), records: records, editing: false) { _ in }
          } label: {
            VStack(alignment: .leading, spacing: 7) {
              Text(r.station).font(.headline)
              Text(r.date.formatted()).font(.caption).foregroundStyle(.secondary)
              Text(r.modes.map { $0.rawValue + " " + r.final.grade($0) }.joined(separator: "  •  "))
                .font(.subheadline.bold()).foregroundStyle(teal)
            }
          }.swipeActions(edge: .leading) {
            Button("Repeat") { repeatStation(r.station) }.tint(teal)
          }
        }
      }.overlay {
        if records.isEmpty {
          ContentUnavailableView(
            "No saved reports", systemImage: "doc.text",
            description: Text("Review your first assessment to start tracking progress."))
        }
      }
      .navigationTitle("Reports").searchable(text: $search, prompt: "Workstation")
      .toolbar { Button("Done") { dismiss() } }
    }
  }
}
struct Report: View {
  @State var record: Record
  let photos: [Data]
  let records: [Record]
  let editing: Bool
  var saved: (Record) -> Void
  @Environment(\.dismiss) var dismiss
  @State var selected: Mode?
  var reviewed: Int { record.final.findings.filter(\.valid).count }
  @State var error = ""
  @State var enlarged: Data?
  var mode: Mode { selected ?? record.modes[0] }
  var body: some View {
    if editing { NavigationStack { page } } else { page }
  }
  var page: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        Text(record.station).font(.title.bold())
        Text("\(record.date.formatted()) • \(record.engine) • Rubric \(record.version)").font(
          .caption)
        if record.modes.count > 1 {
          Menu {
            ForEach(record.modes, id: \.self) { m in Button(m.rawValue) { selected = m } }
          } label: {
            HStack {
              Text(mode.rawValue)
              Spacer()
              Text("Change chart")
              Image(systemName: "chevron.down")
            }.font(.headline).card()
          }
        } else {
          Text(mode.rawValue).font(.headline)
        }
        if !editing || record.final.assessed(mode).contains(where: { $0.item != "Sustain" }) {
          Summary(record: record, mode: mode, records: records, editing: editing)
        }
        Text("Evidence").font(.title2.bold())
        HStack {
          ForEach(photos.indices, id: \.self) { i in
            if let img = UIImage(data: photos[i]) {
              Button {
                enlarged = photos[i]
              } label: {
                VStack {
                  Image(uiImage: img).resizable().scaledToFit().frame(maxHeight: 105)
                  Text("Photo \(i+1)").font(.caption)
                }
              }
            }
          }
        }
        if editing {
          TextField("Report comments", text: $record.comment, axis: .vertical).lineLimit(2...6)
            .card()
        } else if !record.comment.isEmpty {
          Text(record.comment).card()
        }
        if record.version == "2.0" {
          Text(
            "Each verified criterion counts equally. A missed unit costs its share of that criterion. N/A is excluded."
          ).font(.footnote)
          if editing {
            Text("Inspect every criterion").font(.title2.bold())
            Text(
              "Mark all applicable units once. Use the same boundaries and camera angles on each visit. Back discards unconfirmed edits."
            ).font(.subheadline)
          }
          if !editing || reviewed > 0 { Recovery(review: record.final, mode: mode) }
          ForEach(record.final.findings.indices, id: \.self) { i in
            let f = record.final.findings[i]
            if f.item == "Sustain" {
              VStack(alignment: .leading, spacing: 8) {
                Text("Sustain • " + (f.rate.map { number($0) + "%" } ?? "N/A")).font(.headline)
                Text(f.rule?.standard ?? "")
                Text(f.evidence).font(.footnote)
                Text(f.action).foregroundStyle(teal)
              }.card()
            } else {
              NavigationLink {
                Inspection(
                  finding: $record.final.findings[i], photos: photos, text: record.recognized ?? [],
                  editing: editing)
              } label: {
                HStack {
                  VStack(alignment: .leading, spacing: 5) {
                    Text(f.item).font(.headline)
                    if let excluded = f.excluded {
                      Text("N/A • " + excluded).font(.footnote)
                    } else if let rate = f.rate {
                      Text("\(number(rate))% • \(f.misses) missed of \(f.pins?.count ?? 0)").font(
                        .subheadline)
                    } else {
                      Text(f.rule?.standard ?? "").font(.footnote).foregroundStyle(.secondary)
                    }
                  }
                  Spacer()
                  Image(systemName: f.valid ? "checkmark.circle.fill" : "chevron.right")
                    .foregroundStyle(teal)
                }.multilineTextAlignment(.leading).card()
              }.buttonStyle(.plain)
            }
          }
        } else {
          Text("Legacy rubric • 1 to 5, N/A excluded").font(.footnote)
          ForEach(record.final.findings.indices, id: \.self) { i in
            let f = record.final.findings[i]
            VStack(alignment: .leading, spacing: 6) {
              Text(f.item + " • " + (f.score.map { "\($0)/5" } ?? "N/A")).bold()
              if let n = f.photo { Text("Photo \(n)") }
              Text(f.evidence)
              Text(f.action).foregroundStyle(teal)
              if let reason = record.reasons[f.item] { Text("Reviewer • " + reason) }
              if record.original.findings.indices.contains(i), record.original.findings[i] != f {
                let old = record.original.findings[i]
                Text(
                  "Original • \(old.score.map(String.init) ?? "N/A") • Photo \(old.photo.map(String.init) ?? "—")"
                )
                Text(old.evidence + " " + old.action)
              }
            }.card()
          }
        }
        if editing {
          let count = record.final.findings.count
          Button {
            do {
              try record.save(photos)
              saved(record)
            } catch { self.error = error.localizedDescription }
          } label: {
            Text("Save report  •  \(reviewed)/\(count) reviewed").primary()
          }.disabled(reviewed != count).opacity(reviewed == count ? 1 : 0.5)
        }
      }.padding()
    }.background(paper).scrollDismissesKeyboard(.interactively)
      .navigationTitle(editing ? "Check findings" : "Saved report").navigationBarTitleDisplayMode(
        .inline
      )
      .toolbar {
        if editing { ToolbarItem(placement: .cancellationAction) { Button("Back") { dismiss() } } }
      }
      .alert("Save failed", isPresented: Binding(get: { !error.isEmpty }, set: { _ in error = "" }))
    {
      Button("OK") {}
    } message: {
      Text(error)
    }
      .sheet(isPresented: Binding(get: { enlarged != nil }, set: { _ in enlarged = nil })) {
        if let data = enlarged, let img = UIImage(data: data) {
          VStack {
            Button("Done") { enlarged = nil }
            Image(uiImage: img).resizable().scaledToFit()
          }
        }
      }
  }
}
struct Recovery: View {
  let review: Review
  let mode: Mode
  var body: some View {
    let scored = review.assessed(mode)
    let gaps = scored.filter { ($0.rate ?? 100) < 100 }.sorted { $0.rate! < $1.rate! }
    if !gaps.isEmpty {
      VStack(alignment: .leading, spacing: 12) {
        Text("\(mode.rawValue) • Points to recover").font(.headline)
        ForEach(gaps, id: \.item) { f in
          let impact = f.impact(scored.count)
          Divider()
          Text("\(f.item) • −\(number(impact)) pts").bold()
          if f.item == "Sustain" {
            Text(f.evidence).font(.footnote)
          } else {
            ForEach(Array((f.pins ?? []).enumerated()), id: \.element.id) { i, p in
              if !p.pass {
                Text(
                  "Photo \(p.photo) • #\(i+1) • \(p.note)\n+\(number(impact/Double(f.misses))) overall pts when corrected"
                ).font(.subheadline)
              }
            }
          }
          Text(f.action).font(.subheadline).foregroundStyle(teal)
        }
        Text(
          "Based on current coverage. Verify fixes in a new assessment. Displayed values are rounded."
        ).font(.caption)
      }.card()
    }
  }
}
