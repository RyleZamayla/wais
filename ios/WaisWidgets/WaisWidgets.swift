import SwiftUI
import WidgetKit

// The WAIS home screen and lock screen widgets. They only draw what the app last handed over through
// the shared App Group (see ../Runner/AppDelegate.swift and lib/core/services/home_widgets.dart);
// they never open the database. Taps open the app through wais://app/<route>.

struct WaisEntry: TimelineEntry {
    let date: Date
    let payload: WaisPayload?
}

struct WaisProvider: TimelineProvider {
    func placeholder(in context: Context) -> WaisEntry { WaisEntry(date: Date(), payload: .sample()) }

    func getSnapshot(in context: Context, completion: @escaping (WaisEntry) -> Void) {
        completion(WaisEntry(date: Date(), payload: context.isPreview ? .sample() : WaisPayload.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WaisEntry>) -> Void) {
        let now = Date()
        // Look again just after midnight: "today" and, at month end, the budget have moved on by then.
        let next = Calendar.current.nextDate(after: now, matching: DateComponents(hour: 0, minute: 1), matchingPolicy: .nextTime)
            ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: [WaisEntry(date: now, payload: WaisPayload.load())], policy: .after(next)))
    }
}

private func url(_ route: String) -> URL { URL(string: "wais://app\(route)")! }

private enum LockScreenShape { case rectangular, circular }

/// The home screen sizes, plus a lock screen size on iOS 16 and later.
private func families(_ base: [WidgetFamily], lockScreen: LockScreenShape) -> [WidgetFamily] {
    if #available(iOS 16.0, *) {
        return base + [lockScreen == .rectangular ? WidgetFamily.accessoryRectangular : WidgetFamily.accessoryCircular]
    }
    return base
}

extension View {
    /// The widget's background: the container background from iOS 17, a plain background before.
    @ViewBuilder func waisWidgetBackground(accent: Bool = false) -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(for: .widget) { WaisBackground(accent: accent) }
        } else {
            self.padding(14).background(WaisBackground(accent: accent))
        }
    }
}

// MARK: - Today and streak

struct TodayEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WaisEntry

    var body: some View {
        content.widgetURL(url("/trans"))
    }

    @ViewBuilder private var content: some View {
        if #available(iOS 16.0, *), family == .accessoryRectangular {
            let p = entry.payload
            let fresh = p?.isToday(entry.date) ?? false
            VStack(alignment: .leading, spacing: 1) {
                Text(fresh ? (p?.str("todaySpent") ?? "–") : "–").font(.headline).waisPrivate()
                Text(p?.str("streakText") ?? "WAIS").font(.caption)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            WaisTodayView(p: entry.payload, now: entry.date).waisWidgetBackground()
        }
    }
}

struct WaisTodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WaisToday", provider: WaisProvider()) { TodayEntryView(entry: $0) }
            .configurationDisplayName("Today and streak")
            .description("Today's spending and your logging streak.")
            .supportedFamilies(families([.systemSmall], lockScreen: .rectangular))
    }
}

// MARK: - Month budget

struct BudgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WaisEntry

    var body: some View {
        content.widgetURL(url("/stats"))
    }

    @ViewBuilder private var content: some View {
        if #available(iOS 16.0, *), family == .accessoryCircular {
            let p = entry.payload
            let ok = (p?.inBudgetMonth(entry.date) ?? false) && (p?.bool("hasBudget") ?? false)
            let spent = ok ? (p?.num("budgetFraction") ?? 0) : 0
            Gauge(value: spent) {
                Image(systemName: "chart.pie")
            } currentValueLabel: {
                Text(ok ? "\(Int((spent * 100).rounded()))" : "–")
            }
            .gaugeStyle(.accessoryCircularCapacity)
        } else {
            WaisBudgetView(p: entry.payload, now: entry.date, wide: family == .systemMedium).waisWidgetBackground()
        }
    }
}

struct WaisBudgetWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WaisBudget", provider: WaisProvider()) { BudgetEntryView(entry: $0) }
            .configurationDisplayName("Month budget")
            .description("What is left of this month's budget.")
            .supportedFamilies(families([.systemSmall, .systemMedium], lockScreen: .circular))
    }
}

// MARK: - Savings goal

struct GoalEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WaisEntry

    var body: some View {
        content.widgetURL(url("/goals"))
    }

    @ViewBuilder private var content: some View {
        if #available(iOS 16.0, *), family == .accessoryCircular {
            let p = entry.payload
            let has = p?.bool("hasGoal") ?? false
            let f = has ? (p?.num("goalFraction") ?? 0) : 0
            Gauge(value: f) {
                Image(systemName: "star")
            } currentValueLabel: {
                Text(has ? "\(Int((f * 100).rounded()))" : "–")
            }
            .gaugeStyle(.accessoryCircularCapacity)
        } else {
            WaisGoalView(p: entry.payload, now: entry.date).waisWidgetBackground()
        }
    }
}

struct WaisGoalWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WaisGoal", provider: WaisProvider()) { GoalEntryView(entry: $0) }
            .configurationDisplayName("Savings goal")
            .description("Progress towards one of your savings goals.")
            .supportedFamilies(families([.systemSmall], lockScreen: .circular))
    }
}

// MARK: - Quick add

struct QuickAddEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WaisEntry

    var body: some View {
        content.widgetURL(url("/transactions/new"))
    }

    @ViewBuilder private var content: some View {
        if #available(iOS 16.0, *), family == .accessoryCircular {
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "plus").font(.title2.weight(.bold))
            }
        } else {
            WaisQuickAddView(p: entry.payload).waisWidgetBackground(accent: true)
        }
    }
}

struct WaisQuickAddWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WaisQuickAdd", provider: WaisProvider()) { QuickAddEntryView(entry: $0) }
            .configurationDisplayName("Quick add")
            .description("One tap to log an expense.")
            .supportedFamilies(families([.systemSmall], lockScreen: .circular))
    }
}

@main
struct WaisWidgetsBundle: WidgetBundle {
    var body: some Widget {
        WaisTodayWidget()
        WaisBudgetWidget()
        WaisGoalWidget()
        WaisQuickAddWidget()
    }
}
