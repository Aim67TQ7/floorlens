import AVFoundation
import PhotosUI
import SwiftUI

let ink = Color(red: 0.035, green: 0.19, blue: 0.22)
let teal = Color(red: 0.01, green: 0.43, blue: 0.39)
let lime = Color(red: 0.77, green: 0.96, blue: 0.48)
let paper = Color(red: 0.95, green: 0.96, blue: 0.95)
extension View {
  func card() -> some View {
    padding(16).background(.white, in: RoundedRectangle(cornerRadius: 20))
  }
  func primary() -> some View {
    font(.headline).frame(maxWidth: .infinity).padding(16).background(ink, in: Capsule())
      .foregroundStyle(lime)
  }
}
@main struct FloorLens: App {
  var body: some Scene {
    WindowGroup {
      #if DEBUG && targetEnvironment(simulator)
        if CommandLine.arguments.contains("-testReport") {
          TestReport()
        } else if CommandLine.arguments.contains("-example") {
          SampleEvidence().preferredColorScheme(.light)
        } else if CommandLine.arguments.contains("-inspect") {
          TestInspection()
        } else {
          Home().tint(teal).preferredColorScheme(.light)
        }
      #else
        Home().tint(teal).preferredColorScheme(.light)
      #endif
    }
  }
}
struct Home: View {
  @State var records = Record.load()
  @State var name = ""
  @State var comment = ""
  @State var modes: Set<Mode> = [.five]
  @State var photos = [Data]()
  @State var selection = [PhotosPickerItem]()
  @State var camera = false
  @State var history = false
  @State var showSaved = false
  @State var settings = false
  @State var draft: Record?
  @State var busy = ""
  @State var error = ""
  var ready: Bool {
    !photos.isEmpty && !modes.isEmpty
      && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }
  var optionsList: some View {
    VStack(spacing: 0) {
      ForEach(Mode.allCases, id: \.self) { mode in
        Button {
          if modes.contains(mode) { modes.remove(mode) } else { modes.insert(mode) }
        } label: {
          HStack {
            VStack(alignment: .leading, spacing: 4) {
              Text(mode.rawValue).font(.headline)
              Text(mode.details).font(.caption).foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
            }
            Spacer()
            Image(systemName: modes.contains(mode) ? "checkmark.circle.fill" : "circle").font(
              .title2
            ).foregroundStyle(modes.contains(mode) ? teal : .gray.opacity(0.5))
          }.padding(.vertical, 12).contentShape(Rectangle())
        }.buttonStyle(.plain)
        if mode != .better { Divider() }
      }
    }.padding(.horizontal, 16).background(.white, in: RoundedRectangle(cornerRadius: 20))
  }
  var capture: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Text("Workspace photos").font(.headline)
        Spacer()
        Text("\(photos.count) / 4").monospacedDigit().foregroundStyle(lime)
      }
      HStack(spacing: 8) {
        ForEach(0..<4, id: \.self) { i in
          RoundedRectangle(cornerRadius: 13).fill(.white.opacity(0.09)).aspectRatio(
            0.88, contentMode: .fit
          )
          .overlay {
            if i < photos.count, let img = UIImage(data: photos[i]) {
              GeometryReader { g in
                Image(uiImage: img).resizable().scaledToFill().frame(
                  width: g.size.width, height: g.size.height
                ).clipShape(RoundedRectangle(cornerRadius: 13))
              }
              .overlay(alignment: .topTrailing) {
                Button {
                  photos.remove(at: i)
                } label: {
                  Image(systemName: "xmark.circle.fill").symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.7)).padding(6)
                }.accessibilityLabel("Remove photo \(i+1)")
              }
            } else {
              Text("0\(i+1)").font(.caption.monospaced()).foregroundStyle(
                .white.opacity(0.65))
            }
          }
        }
      }
      Text("Start wide. Add the bench, storage and floor.").font(.footnote)
      if photos.count < 4 {
        HStack {
          Button {
            Task { await openCamera() }
          } label: {
            Label("Camera", systemImage: "camera.fill").frame(maxWidth: .infinity).padding(
              .vertical, 12
            ).background(lime, in: Capsule()).foregroundStyle(ink)
          }
          PhotosPicker(
            selection: $selection, maxSelectionCount: 4 - photos.count,
            selectionBehavior: .ordered, matching: .images
          ) {
            Label("Library", systemImage: "photo").frame(maxWidth: .infinity).padding(
              .vertical, 12
            ).background(.white.opacity(0.13), in: Capsule())
          }
        }.font(.subheadline.bold())
      }
    }.padding(18).foregroundStyle(.white).background(
      ink, in: RoundedRectangle(cornerRadius: 24))
  }
  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          HStack {
            Image(systemName: "viewfinder.circle.fill").foregroundStyle(teal)
            Text("FloorLens").bold()
            Spacer()
            Button {
              history = true
            } label: {
              Label("Reports", systemImage: "clock.arrow.circlepath").font(.subheadline.bold())
            }
            Button {
              settings = true
            } label: {
              Image(systemName: "gearshape").padding(.leading, 8)
            }.accessibilityLabel("Settings")
          }.font(.title2)
          Text("New assessment").font(.largeTitle.bold())
          HStack {
            Image(systemName: "mappin.and.ellipse")
            TextField("Workstation name", text: $name)
            if !records.isEmpty {
              Menu {
                ForEach(Set(records.map(\.station)).sorted(), id: \.self) { s in
                  Button(s) { name = s }
                }
              } label: {
                Image(systemName: "chevron.down.circle.fill")
              }
            }
          }.card()
          capture
          HStack {
            Text("Review types").font(.headline)
            Spacer()
            Text("Select any").font(.caption).foregroundStyle(.secondary)
          }
          optionsList
          TextField("Notes or comments", text: $comment, axis: .vertical).lineLimit(2...6).card()
          Button {
            settings = true
          } label: {
            Label(
              "On this iPhone • Scoring guide", systemImage: "checkmark.shield"
            ).font(.footnote)
          }
        }.padding(18)
      }.scrollDismissesKeyboard(.interactively).background(paper)
        .safeAreaInset(edge: .bottom) {
          Button {
            Task { await grade() }
          } label: {
            Label("Grade workspace", systemImage: "sparkles").primary()
          }.disabled(!ready).opacity(ready ? 1 : 0.5).padding(.horizontal).padding(.vertical, 6)
            .background(paper)
        }
        .toolbar(.hidden, for: .navigationBar)
    }.foregroundStyle(ink)
      .disabled(!busy.isEmpty)
      .overlay {
        if !busy.isEmpty {
          ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack {
              ProgressView()
              Text(busy)
            }.card()
          }
        }
      }
      .alert("FloorLens", isPresented: Binding(get: { !error.isEmpty }, set: { _ in error = "" })) {
        Button("OK") {}
      } message: {
        Text(error)
      }
      .onChange(of: selection) { _, items in
        guard !items.isEmpty else { return }
        Task {
          busy = "Preparing photos…"
          for item in items {
            if let data = try? await item.loadTransferable(type: Data.self),
              let img = UIImage(data: data)
            {
              add(img)
            } else {
              error = "A photo couldn’t be loaded. Try another image."
            }
          }
          selection = []
          busy = ""
        }
      }
      .fullScreenCover(isPresented: $camera) {
        Camera { img in
          camera = false
          if let img { add(img) }
        }.ignoresSafeArea()
      }
      .sheet(isPresented: $settings) { Guide() }
      .sheet(isPresented: $history) {
        History(records: $records) { s in
          name = s
          history = false
        }
      }
      .fullScreenCover(
        item: $draft,
        onDismiss: {
          if showSaved {
            showSaved = false
            history = true
          }
        }
      ) { r in
        Report(record: r, photos: photos, records: records, editing: true) { saved in
          records.insert(saved, at: 0)
          photos = []
          comment = ""
          showSaved = true
          draft = nil
        }
      }
  }
  func openCamera() async {
    guard UIImagePickerController.isSourceTypeAvailable(.camera),
      await AVCaptureDevice.requestAccess(for: .video)
    else {
      error = "Camera unavailable. Check camera access in Settings or choose Library."
      return
    }
    camera = true
  }
  func add(_ image: UIImage) {
    guard photos.count < 4 else { return }
    let scale = min(1, 1400 / max(image.size.width, image.size.height))
    let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = true
    photos.append(
      UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.83) {
        _ in image.draw(in: CGRect(origin: .zero, size: size))
      })
  }
  func grade() async {
    busy = "Reading photo text on this iPhone…"
    defer { busy = "" }
    let request = Request(photos: photos, modes: Mode.allCases.filter { modes.contains($0) })
    let text = await Native.read(photos)
    draft = Record.native(
      station: name.trimmingCharacters(in: .whitespacesAndNewlines), comment: comment,
      request: request, history: records, text: text)
  }
}
struct Camera: UIViewControllerRepresentable {
  var finish: (UIImage?) -> Void
  func makeCoordinator() -> Delegate { Delegate(finish) }
  func makeUIViewController(context: Context) -> UIImagePickerController {
    let picker = UIImagePickerController()
    picker.sourceType = .camera
    picker.delegate = context.coordinator
    return picker
  }
  func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}
  class Delegate: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    let done: (UIImage?) -> Void
    init(_ done: @escaping (UIImage?) -> Void) { self.done = done }
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { done(nil) }
    func imagePickerController(
      _ picker: UIImagePickerController,
      didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) { done(info[.originalImage] as? UIImage) }
  }
}

#if DEBUG && targetEnvironment(simulator)
  struct TestReport: View {
    let records: [Record]
    init() {
      var values = [Record]()
      for (offset, points) in [[2, 3, 2, 2], [3, 4, 3, 3], [4, 5, 4, 4]].enumerated() {
        let items = Mode.five.items.enumerated().map { i, item in
          Finding(
            item: item, score: i == 4 ? nil : points[i], evidence: "Simulator fixture",
            action: "Review labels", photo: i == 4 ? nil : 1)
        }
        let review = Review(findings: items)
        let record = Record(
          date: Calendar.current.date(byAdding: .day, value: offset - 2, to: Date())!,
          station: "Sample bench", comment: "Test only", modes: [.five], engine: "Fixture",
          original: review, final: review)
        let data = UIImage(systemName: "hammer")!.pngData()!
        try! record.save([data])
        let saved = Record.load().first { $0.id == record.id }!
        precondition(saved.photos().first == data && saved.comment == "Test only")
        values.append(saved)
        try! FileManager.default.removeItem(at: record.folder)
      }
      records = values
    }
    var body: some View {
      NavigationStack {
        Report(record: records.last!, photos: [], records: records, editing: false) { _ in }
      }
    }
  }
#endif
#if DEBUG && targetEnvironment(simulator)
  struct TestInspection: View {
    @State var finding = Finding(
      item: "Standardize", evidence: "", action: rules["Standardize"]!.fix,
      rule: rules["Standardize"], pins: [], confirmed: false)
    let data = UIGraphicsImageRenderer(size: CGSize(width: 680, height: 380)).jpegData(
      withCompressionQuality: 0.9
    ) { ctx in
      UIColor.systemGray5.setFill()
      ctx.fill(CGRect(x: 0, y: 0, width: 680, height: 380))
      for i in 0...7 {
        let x = CGFloat(24 + i % 4 * 162)
        let y = CGFloat(30 + i / 4 * 174)
        UIColor.systemBlue.setFill()
        ctx.fill(CGRect(x: x, y: y, width: 144, height: 130))
        if i < 5 {
          UIColor.white.setFill()
          ctx.fill(CGRect(x: x + 12, y: y + 42, width: 120, height: 42))
          ("BIN 0\(i+1)" as NSString).draw(
            at: CGPoint(x: x + 22, y: y + 45),
            withAttributes: [
              .font: UIFont.boldSystemFont(ofSize: 26), .foregroundColor: UIColor.black,
            ])
        }
      }
    }
    var body: some View {
      NavigationStack {
        if let rate = finding.rate {
          Text(number(rate) + "%")
        } else {
          Inspection(finding: $finding, photos: [data], text: [], editing: true)
        }
      }.tint(teal)
    }
  }
#endif
#if DEBUG && targetEnvironment(simulator)
  struct SampleEvidence: View {
    let image = TestInspection().data
    @State var example: Finding
    init() {
      var f = Finding(
        item: "Standardize", evidence: "", action: rules["Standardize"]!.fix,
        rule: rules["Standardize"], pins: [], confirmed: true)
      for i in 0..<8 {
        f.pins?.append(
          Pin(
            photo: 1, x: Double(96 + (i % 4) * 162) / 680, y: Double(50 + (i / 4) * 174) / 380,
            pass: i < 5, note: i < 5 ? "" : "No identifier on the front of this bin."))
      }
      _example = State(initialValue: f)
    }
    var body: some View {
      NavigationStack { Inspection(finding: $example, photos: [image], text: [], editing: false) }
    }
  }
#endif
