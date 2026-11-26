import SwiftUI

// What the widgets draw. Kept free of WidgetKit so the same views can be rendered to pictures
// (tool/render_ios_widgets.sh) and so the extension file stays small. The figures come from the
// app as finished text and numbers (lib/core/services/home_widgets.dart); nothing is worked out here.

enum WaisColor {
    static let teal = Color(red: 46 / 255, green: 196 / 255, blue: 182 / 255)
    static let amber = Color(red: 1, green: 180 / 255, blue: 84 / 255)
    static let rose = Color(red: 240 / 255, green: 100 / 255, blue: 126 / 255)
    static let mint = Color(red: 61 / 255, green: 220 / 255, blue: 151 / 255)
    static let muted = Color(red: 159 / 255, green: 176 / 255, blue: 195 / 255)
    static let soft = Color(red: 184 / 255, green: 196 / 255, blue: 210 / 255)
    static let ink = Color(red: 15 / 255, green: 26 / 255, blue: 36 / 255)
    static let track = Color.white.opacity(0.2)

    /// From a Flutter colour value such as 0xFF2EC4B6.
    static func argb(_ v: Int) -> Color {
        Color(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

struct WaisBackground: View {
    var accent = false
    var body: some View {
        LinearGradient(
            colors: accent
                ? [WaisColor.mint, WaisColor.teal]
                : [Color(red: 34 / 255, green: 56 / 255, blue: 77 / 255), Color(red: 15 / 255, green: 26 / 255, blue: 36 / 255)],
            startPoint: accent ? .topLeading : .top,
            endPoint: accent ? .bottomTrailing : .bottom
        )
    }
}

// MARK: - The figures the app hands over

struct WaisPayload {
    static let group = "group.com.ryle.cashcompass"
    let raw: [String: Any]

    static func load() -> WaisPayload? {
        guard let text = UserDefaults(suiteName: group)?.string(forKey: "payload"),
              let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        return WaisPayload(raw: object)
    }

    func str(_ key: String, _ fallback: String = "") -> String { raw[key] as? String ?? fallback }
    func bool(_ key: String) -> Bool { (raw[key] as? NSNumber)?.boolValue ?? false }
    func num(_ key: String) -> Double { (raw[key] as? NSNumber)?.doubleValue ?? 0 }
    func int(_ key: String) -> Int { (raw[key] as? NSNumber)?.intValue ?? 0 }
    func list(_ key: String) -> [Double] { (raw[key] as? [NSNumber])?.map { $0.doubleValue } ?? [] }

    static func dayKey(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// True while the figures were made for today (they are made when the app last ran).
    func isToday(_ now: Date) -> Bool { str("day") == WaisPayload.dayKey(now) }

    /// True while today falls inside the budget month the figures were made for.
    func inBudgetMonth(_ now: Date) -> Bool {
        let t = WaisPayload.dayKey(now)
        return t >= str("monthStart") && t < str("monthEnd")
    }

    /// Made-up figures for the widget gallery and for pictures.
    static func sample(now: Date = Date()) -> WaisPayload {
        let cal = Calendar.current
        let first = cal.date(from: cal.dateComponents([.year, .month], from: now)) ?? now
        let next = cal.date(byAdding: .month, value: 1, to: first) ?? now
        return WaisPayload(raw: [
            "day": dayKey(now), "monthStart": dayKey(first), "monthEnd": dayKey(next), "hidden": false,
            "lblToday": "Today", "lblAdd": "Add", "lblOpen": "Open WAIS to update", "lblBudget": "Budget",
            "todaySpent": "₱485", "todayNote": "Logged today", "streak": 12, "streakText": "12-day streak", "streakDone": true,
            "week": [0.5, 0.8, 1.0, 0.25, 0.1, 0.6, 0.35],
            "hasBudget": true, "budgetBig": "₱14,000", "budgetSub": "left of ₱75,000", "budgetFraction": 0.81,
            "budgetOver": false, "budgetDays": "5 days left",
            "hasGoal": true, "goalName": "Emergency fund", "goalBig": "58%", "goalSub": "₱176.2k of ₱300k",
            "goalFraction": 0.58, "goalReached": false, "goalColor": 0xFF2EC4B6,
        ])
    }
}

// MARK: - Small pieces

struct WaisRing: View {
    let fraction: Double
    let color: Color
    var lineWidth: CGFloat = 10
    var body: some View {
        ZStack {
            Circle().stroke(WaisColor.track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(fraction, 0), 1)))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

struct WaisBar: View {
    let fraction: Double
    let color: Color
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(WaisColor.track)
                if fraction > 0 {
                    Capsule().fill(color).frame(width: max(8, g.size.width * CGFloat(min(max(fraction, 0), 1))))
                }
            }
        }
        .frame(height: 8)
    }
}

struct WaisWeek: View {
    let shape: [Double]
    var height: CGFloat = 34
    var body: some View {
        HStack(alignment: .bottom, spacing: 4) {
            ForEach(0..<shape.count, id: \.self) { i in
                Capsule()
                    .fill(i == shape.count - 1 ? WaisColor.teal : WaisColor.track)
                    .frame(height: max(4, height * CGFloat(min(max(shape[i], 0), 1))))
            }
        }
        .frame(height: height, alignment: .bottom)
    }
}

/// Sizes that follow the room the widget really has. A small widget is 170 pt wide on the biggest
/// phones and about 141 pt on the smallest, and the system keeps 16 pt of margin inside it, so
/// everything is worked out from the content area instead of fixed numbers.
struct WaisMetrics {
    let w: CGFloat
    let h: CGFloat
    /// 1 on a big phone's small widget, down to about 0.8 on the smallest.
    var s: CGFloat { min(1, max(0.78, w / 138)) }
    var label: CGFloat { 10.5 * s }
    var big: CGFloat { 25 * s }
    var body: CGFloat { 12 * s }
    var foot: CGFloat { 12.5 * s }
    /// Tall enough for the extra chart on Today?
    var roomForChart: Bool { h >= 104 }
    var chartHeight: CGFloat { min(30, max(18, (h - 100) * 0.9 + 18)) }
}

struct WaisLabel: View {
    let text: String
    var size: CGFloat = 11
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: size, weight: .semibold))
            .tracking(0.6)
            .foregroundColor(WaisColor.muted)
            .lineLimit(1)
    }
}

extension View {
    /// Hides the text from the lock screen when the phone is locked (iOS 15 and later).
    @ViewBuilder func waisPrivate() -> some View {
        if #available(iOS 15.0, macOS 12.0, *) { self.privacySensitive() } else { self }
    }
}

// MARK: - The widgets

/// Today's spending, the streak and the last seven days.
struct WaisTodayView: View {
    let p: WaisPayload?
    let now: Date

    var body: some View {
        GeometryReader { g in
            let m = WaisMetrics(w: g.size.width, h: g.size.height)
            let fresh = p?.isToday(now) ?? false
            VStack(alignment: .leading, spacing: 2 * m.s) {
                WaisLabel(text: p?.str("lblToday", "Today") ?? "Today", size: m.label)
                Text(p == nil ? "–" : (fresh ? p!.str("todaySpent") : "–"))
                    .font(.system(size: m.big, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .waisPrivate()
                Text(p == nil ? "Open WAIS to set up" : (fresh ? p!.str("todayNote") : p!.str("lblOpen")))
                    .font(.system(size: m.body))
                    .foregroundColor(WaisColor.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 2)
                if fresh, m.roomForChart, let p = p, p.list("week").count == 7 {
                    WaisWeek(shape: p.list("week"), height: m.chartHeight).padding(.bottom, 4 * m.s)
                }
                Text(p?.str("streakText") ?? "")
                    .font(.system(size: m.foot, weight: .semibold))
                    .foregroundColor(p != nil && p!.bool("streakDone") && fresh ? WaisColor.amber : WaisColor.soft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
        }
    }
}

/// What is left of this month's budget. [wide] adds a ring beside the text.
struct WaisBudgetView: View {
    let p: WaisPayload?
    let now: Date
    var wide = false

    var body: some View {
        GeometryReader { g in
            let m = WaisMetrics(w: wide ? g.size.width / 2 : g.size.width, h: g.size.height)
            let ok = (p?.inBudgetMonth(now) ?? false)
            let over = ok && (p?.bool("budgetOver") ?? false)
            let accent = over ? WaisColor.rose : WaisColor.teal
            let hasBudget = ok && (p?.bool("hasBudget") ?? false)
            let fraction = hasBudget ? (p?.num("budgetFraction") ?? 0) : 0
            HStack(spacing: 12 * m.s) {
                VStack(alignment: .leading, spacing: 2 * m.s) {
                    WaisLabel(text: p?.str("lblBudget", "Budget") ?? "Budget", size: m.label)
                    Text(p == nil || !ok ? "–" : p!.str("budgetBig"))
                        .font(.system(size: m.big, weight: .bold))
                        .foregroundColor(over ? WaisColor.rose : .white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .waisPrivate()
                    Text(p == nil ? "Open WAIS to set up" : (ok ? p!.str("budgetSub") : p!.str("lblOpen")))
                        .font(.system(size: m.body))
                        .foregroundColor(WaisColor.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 2)
                    if !wide {
                        WaisBar(fraction: fraction, color: accent).padding(.bottom, 5 * m.s)
                    }
                    Text(hasBudget && (p?.isToday(now) ?? false) ? p!.str("budgetDays") : " ")
                        .font(.system(size: m.foot))
                        .foregroundColor(WaisColor.soft)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                if wide {
                    ZStack {
                        WaisRing(fraction: fraction, color: accent, lineWidth: 11)
                        VStack(spacing: 0) {
                            Text("\(Int((fraction * 100).rounded()))%")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white)
                            Text(p?.str("lblSpent", "spent") ?? "spent")
                                .font(.system(size: 10))
                                .foregroundColor(WaisColor.muted)
                        }
                    }
                    .frame(width: min(g.size.height, 104), height: min(g.size.height, 104))
                }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
    }
}

/// Progress towards a savings goal. The ring takes whatever room is left between the name and the
/// figures, so nothing touches.
struct WaisGoalView: View {
    let p: WaisPayload?
    let now: Date

    var body: some View {
        GeometryReader { g in
            let m = WaisMetrics(w: g.size.width, h: g.size.height)
            let has = p?.bool("hasGoal") ?? false
            let reached = has && (p?.bool("goalReached") ?? false)
            let color = has ? (reached ? WaisColor.mint : WaisColor.argb(p!.int("goalColor"))) : WaisColor.teal
            let textH = (13 + 12) * m.s + 26
            let ring = max(40, min(g.size.width, g.size.height - textH))
            VStack(spacing: 7 * m.s) {
                Text(p == nil ? "Open WAIS to set up" : p!.str("goalName"))
                    .font(.system(size: 12.5 * m.s, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                ZStack {
                    WaisRing(fraction: has ? p!.num("goalFraction") : 0, color: color, lineWidth: max(7, ring * 0.11))
                    Text(has ? p!.str("goalBig") : "–")
                        .font(.system(size: ring * 0.24, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                        .padding(.horizontal, ring * 0.2)
                }
                .frame(width: ring, height: ring)
                Text(has ? p!.str("goalSub") : " ")
                    .font(.system(size: 10.5 * m.s))
                    .foregroundColor(WaisColor.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .waisPrivate()
            }
            .frame(width: g.size.width, height: g.size.height)
        }
    }
}

/// One tap to the new-transaction form.
struct WaisQuickAddView: View {
    let p: WaisPayload?
    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 3).fill(WaisColor.ink).frame(width: 34, height: 6)
                RoundedRectangle(cornerRadius: 3).fill(WaisColor.ink).frame(width: 6, height: 34)
            }
            .frame(width: 40, height: 40)
            Text(p?.str("lblAdd", "Add") ?? "Add")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(WaisColor.ink)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
