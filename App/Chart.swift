import Charts
import SwiftUI

struct Summary: View {
  let record: Record
  let mode: Mode
  let records: [Record]
  let editing: Bool
  var values: [Double?] {
    mode.items.map { item in record.final.findings.first { $0.item == item }?.rate }
  }
  var body: some View {
    VStack(spacing: 12) {
      HStack {
        VStack(alignment: .leading) {
          Text(editing ? "Provisional" : (values.contains(nil) ? "Partial score" : "Final score"))
            .font(.headline)
          Text("\(values.compactMap{$0}.count) of \(values.count) criteria scored").font(.caption)
        }
        Spacer()
        Text(record.final.grade(mode)).font(.largeTitle.bold()).foregroundStyle(lime)
      }
      Radar(names: mode.items, values: values).frame(height: 225)
      Text("Outer ring = 100%  •  Open ring = not assessed").font(.caption)
    }.padding().foregroundStyle(.white).background(ink, in: RoundedRectangle(cornerRadius: 22))
    if !editing {
      let days = record.trend(mode, records)
      VStack(alignment: .leading, spacing: 10) {
        HStack {
          Text("Daily trend").font(.headline)
          Spacer()
          if days.count > 1 {
            let delta = days.last!.1 - days[days.count - 2].1
            Text(String(format: "%+.1f pts", delta)).bold().foregroundStyle(
              delta >= 0 ? teal : .orange)
          }
        }
        if !days.isEmpty {
          Chart(days, id: \.0) { day in
            LineMark(x: .value("Date", day.0), y: .value("Score", day.1)).foregroundStyle(teal)
            PointMark(x: .value("Date", day.0), y: .value("Score", day.1)).foregroundStyle(teal)
          }.chartXAxis {
            AxisMarks(
              values: days.count <= 5
                ? days.map { $0.0 } : [days.first!.0, days[days.count / 2].0, days.last!.0]
            ) { value in
              AxisGridLine()
              AxisValueLabel(centered: false, anchor: .top) {
                if let d = value.as(Date.self) {
                  Text(d.formatted(.dateTime.month(.abbreviated).day()))
                }
              }
            }
          }.chartXScale(range: .plotDimension(startPadding: 22, endPadding: 22)).chartYScale(
            domain: 0...100
          ).frame(height: 135)
        }
        Text(
          days.count < 2
            ? "A second comparable day is needed to show change."
            : "Change from the previous assessed day."
        ).font(.subheadline)
        Text(
          "Daily averages through this report for the same station, review type, engine, rubric and scored criteria."
        ).font(.caption).foregroundStyle(.secondary)
      }.card()
    }
  }
}
struct Radar: View {
  let names: [String]
  let values: [Double?]
  var body: some View {
    Canvas { ctx, size in
      let n = names.count
      let radius = min(size.height / 2 - 25, size.width / 2 - 63)
      func point(_ index: Int, _ distance: Double) -> CGPoint {
        let angle = Double(index) * 2 * Double.pi / Double(n)
        return CGPoint(
          x: size.width / 2 + sin(angle) * distance,
          y: size.height / 2 - cos(angle) * distance + (n == 3 ? 16 : 0))
      }
      for ring in 1...5 {
        var path = Path()
        path.addLines((0..<n).map { point($0, radius * Double(ring) / 5) })
        path.closeSubpath()
        ctx.stroke(path, with: .color(.white.opacity(0.27)), lineWidth: 1)
      }
      var line = Path()
      for i in names.indices {
        var axis = Path()
        axis.move(to: point(i, 0))
        axis.addLine(to: point(i, radius))
        ctx.stroke(axis, with: .color(.white.opacity(0.24)), lineWidth: 1)
        let label = names[i] == "Set in order" ? "Set" : names[i]
        ctx.draw(
          Text(label).font(.caption2.bold()).foregroundColor(.white),
          at: point(i, radius + (i == 0 ? 18 : 30)))
        if let value = values[i] {
          let p = point(i, radius * value / 100)
          let j = (i + 1) % n
          line.move(to: p)
          if let next = values[j] { line.addLine(to: point(j, radius * next / 100)) }
          ctx.fill(
            Path(ellipseIn: CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8)), with: .color(lime)
          )
        } else {
          let p = point(i, radius)
          ctx.stroke(
            Path(ellipseIn: CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8)),
            with: .color(.white), lineWidth: 2)
        }
      }
      ctx.stroke(line, with: .color(lime), lineWidth: 2.5)
    }.accessibilityLabel(
      names.indices.map { "\(names[$0]) \(values[$0].map(number) ?? "unscored")" }.joined(
        separator: ", "))
  }
}
