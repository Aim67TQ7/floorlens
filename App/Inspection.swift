import SwiftUI

struct MarkedPhoto: View {
  let data: Data
  let pins: [Pin]
  let photo: Int
  var add: ((CGPoint) -> Void)?
  var body: some View {
    if let image = UIImage(data: data) {
      Image(uiImage: image).resizable().scaledToFit().overlay {
        GeometryReader { g in
          ZStack(alignment: .topLeading) {
            Color.clear.contentShape(Rectangle()).accessibilityElement().accessibilityIdentifier(
              "markPhoto"
            ).onTapGesture { point in
              add?(CGPoint(x: point.x / g.size.width, y: point.y / g.size.height))
            }
            ForEach(Array(pins.enumerated()), id: \.element.id) { i, p in
              if p.photo == photo {
                Text("\(i+1)").font(.caption2.bold()).foregroundStyle(.white).frame(
                  width: 25, height: 25
                )
                .background(p.pass ? teal : Color.red, in: Circle()).overlay(
                  Circle().stroke(.white, lineWidth: 1.5)
                )
                .position(x: p.x * g.size.width, y: p.y * g.size.height).allowsHitTesting(false)
              }
            }
          }
        }
      }.clipShape(RoundedRectangle(cornerRadius: 12))
    } else {
      Text("Photo unavailable")
    }
  }
}
struct Inspection: View {
  @Binding var finding: Finding
  let photos: [Data]
  let text: [String]
  let editing: Bool
  @Environment(\.dismiss) var dismiss
  @State var index = 0
  @State var pass = true
  @State var hint = ""
  @State var loading = false
  @State var warning = ""
  @State var local: Finding
  init(finding: Binding<Finding>, photos: [Data], text: [String], editing: Bool) {
    _finding = finding
    self.photos = photos
    self.text = text
    self.editing = editing
    _local = State(initialValue: finding.wrappedValue)
  }
  var pins: [Pin] { local.pins ?? [] }
  var rule: Rule { local.rule! }
  var available: [Int] { photos.indices.filter { !photos[$0].isEmpty } }
  var verified: Finding {
    var copy = local
    copy.confirmed = true
    return copy
  }
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        Text(rule.standard).font(.headline)
        if editing && pins.isEmpty {
          Toggle(
            "Unable to verify",
            isOn: Binding(get: { local.excluded != nil }, set: { local.excluded = $0 ? "" : nil })
          ).card()
        }
        if local.excluded != nil {
          Text("N/A • No points lost").bold()
          if editing {
            TextField(
              "Why can’t this be verified?",
              text: Binding(get: { local.excluded ?? "" }, set: { local.excluded = $0 }),
              axis: .vertical
            ).card()
          } else {
            Text(local.excluded ?? "")
          }
        } else {
          if editing {
            marking
          } else {
            ForEach(available, id: \.self) { i in
              if pins.contains(where: { $0.photo == i + 1 }) {
                Text("Photo \(i+1)").bold()
                MarkedPhoto(data: photos[i], pins: pins, photo: i + 1)
              }
            }
          }
          if !pins.isEmpty {
            Text(
              "\(pins.count-local.misses) of \(pins.count) passed • "
                + (verified.rate.map { number($0) + "%" } ?? "Incomplete")
            ).font(.headline)
            if local.misses > 0 {
              VStack(alignment: .leading, spacing: 6) {
                Text("How to earn full credit").bold()
                Text(rule.fix)
                Text(
                  "Rephotograph the same area. Verify all \(pins.count) units pass. Each fix adds \(number(100/Double(pins.count))) points to this criterion."
                ).font(.footnote)
              }.card()
            }
            ForEach(pins.indices, id: \.self) { i in
              let p = pins[i]
              VStack(alignment: .leading, spacing: 8) {
                HStack {
                  Label(
                    "#\(i+1) • Photo \(p.photo) • \(p.pass ? "Pass":"Miss")",
                    systemImage: p.pass ? "checkmark.circle.fill" : "xmark.circle.fill"
                  ).foregroundStyle(p.pass ? teal : .red).font(.subheadline.bold())
                  Spacer()
                  if editing {
                    Button {
                      local.pins?.remove(at: i)
                    } label: {
                      Image(systemName: "trash")
                    }.accessibilityLabel("Remove mark \(i+1)")
                  }
                }
                if editing {
                  TextField(
                    p.pass ? "Note (optional)" : "What failed here? Required",
                    text: Binding(
                      get: { local.pins?.first(where: { $0.id == p.id })?.note ?? "" },
                      set: { note in
                        if let j = local.pins?.firstIndex(where: { $0.id == p.id }) {
                          local.pins?[j].note = note
                        }
                      }), axis: .vertical
                  ).textFieldStyle(.roundedBorder).accessibilityIdentifier("note-\(i+1)")
                } else if !p.note.isEmpty {
                  Text(p.note)
                }
              }.card()
            }
          }
        }
      }.padding()
    }.background(paper).scrollDismissesKeyboard(.interactively)
      .navigationTitle(local.item).navigationBarTitleDisplayMode(.inline)
      .safeAreaInset(edge: .bottom) {
        if editing {
          Button {
            local.confirmed = true
            finding = local
            dismiss()
          } label: {
            Text(local.excluded != nil ? "Confirm exclusion" : "Confirm complete count").primary()
          }.disabled(!verified.valid).opacity(verified.valid ? 1 : 0.45).padding(.horizontal)
            .padding(.vertical, 6).background(paper)
        }
      }
  }
  @ViewBuilder var marking: some View {
    Text(
      "Choose Pass or Miss, then tap each \(rule.unit) once across all views. Describe each miss below."
    ).font(.subheadline)
    if available.count > 1 {
      Picker("Photo", selection: $index) {
        ForEach(available, id: \.self) { i in Text("Photo \(i+1)").tag(i) }
      }.pickerStyle(.segmented).onChange(of: index) {
        hint = ""
        warning = ""
      }
    }
    Picker("Mark", selection: $pass) {
      Text("✓ Pass").tag(true)
      Text("✕ Miss").tag(false)
    }.pickerStyle(.segmented).tint(pass ? teal : .red)
    MarkedPhoto(data: photos[index], pins: pins, photo: index + 1) { point in
      guard
        !pins.contains(where: {
          $0.photo == index + 1 && hypot($0.x - point.x, $0.y - point.y) < 0.015
        })
      else {
        warning = "Already marked here."
        return
      }
      warning = ""
      local.pins?.append(Pin(photo: index + 1, x: point.x, y: point.y, pass: pass))
    }
    if !warning.isEmpty { Text(warning).font(.footnote) }
    if !pins.isEmpty { Button("Undo last mark") { _ = local.pins?.popLast() } }
    if text.indices.contains(index) {
      DisclosureGroup("Vision text • Photo \(index+1)") {
        Text(text[index]).font(.footnote).textSelection(.enabled)
      }
    }
    if #available(iOS 27, *), Native.hints {
      Button(loading ? "Checking…" : "Ask Apple Intelligence what to check") {
        let i = index
        loading = true
        Task {
          let answer = try? await Native.hint(photos[i], rule: rule)
          if i == index { hint = answer ?? "No suggestion available. Review manually." }
          loading = false
        }
      }.disabled(loading)
      if !hint.isEmpty { Text("Optional prompt • " + hint).font(.footnote) }
    }
  }
}
