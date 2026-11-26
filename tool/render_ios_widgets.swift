// Draws the iOS widget views to PNG files so their design can be checked without a phone or
// simulator. Run through tool/render_ios_widgets.sh.
import AppKit
import SwiftUI

@main
struct RenderWidgets {
    @MainActor
    static func save<V: View>(_ view: V, w: CGFloat, h: CGFloat, name: String, dir: String) {
        let renderer = ImageRenderer(content: view.frame(width: w, height: h))
        renderer.scale = 3
        guard let image = renderer.nsImage, let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:])
        else { print("could not render \(name)"); return }
        try? png.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }

    /// A widget as the home screen shows it: rounded, on its own background, with the usual padding.
    @MainActor
    static func tile<V: View>(_ content: V, accent: Bool = false) -> some View {
        content.padding(16).frame(maxWidth: .infinity, maxHeight: .infinity).background(WaisBackground(accent: accent)).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @MainActor
    static func main() {
        let dir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
        let now = Date()
        let sample = WaisPayload.sample(now: now)
        var hidden = sample.raw
        hidden["todaySpent"] = "••••"; hidden["budgetBig"] = "••••"; hidden["budgetSub"] = "left of ••••"; hidden["goalSub"] = "•••• of ••••"
        var over = sample.raw
        over["budgetOver"] = true; over["budgetBig"] = "₱2,000"; over["budgetSub"] = "over budget"; over["budgetFraction"] = 1.0
        var stale = sample.raw
        stale["day"] = "2000-01-01"; stale["monthStart"] = "2000-01-01"; stale["monthEnd"] = "2000-02-01"
        var reached = sample.raw
        reached["goalBig"] = "Goal reached"; reached["goalReached"] = true; reached["goalFraction"] = 1.0
        let cases: [(String, WaisPayload?)] = [
            ("sample", sample), ("hidden", WaisPayload(raw: hidden)), ("over", WaisPayload(raw: over)),
            ("stale", WaisPayload(raw: stale)), ("reached", WaisPayload(raw: reached)), ("empty", nil),
        ]
        // Small widget sizes in points: the smallest phones, a mid-size phone, the biggest phones.
        for size in [141, 158, 170] {
            let sz = CGFloat(size)
            let suffix = size == 170 ? "" : "@\(size)"
            for (name, p) in cases {
                save(tile(WaisTodayView(p: p, now: now)), w: sz, h: sz, name: "today_\(name)\(suffix)", dir: dir)
                save(tile(WaisBudgetView(p: p, now: now)), w: sz, h: sz, name: "budget_\(name)\(suffix)", dir: dir)
                save(tile(WaisBudgetView(p: p, now: now, wide: true)), w: sz * 2 + 22, h: sz, name: "budgetwide_\(name)\(suffix)", dir: dir)
                save(tile(WaisGoalView(p: p, now: now)), w: sz, h: sz, name: "goal_\(name)\(suffix)", dir: dir)
            }
            save(tile(WaisQuickAddView(p: sample), accent: true), w: sz, h: sz, name: "quickadd\(suffix)", dir: dir)
        }
    }
}
