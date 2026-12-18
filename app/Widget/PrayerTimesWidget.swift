import WidgetKit
import SwiftUI
import AppIntents
import AyatCalc
import AyatDesign

/// «مواقيت الصلاة» on the Home Screen and the Lock Screen: the next prayer with a live countdown,
/// and (medium) all of today's times with the next one marked. Same city list as «يومي»;
/// a new entry is laid at every prayer so the marker moves on its own. Matches the Android widget.

struct PrayerWidgetIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "مواقيت الصلاة"
    static let description = IntentDescription("الصلاة القادمة ومواقيت اليوم")
    @Parameter(title: "المدينة") var city: CityEntity?
}

struct PrayerEntry: TimelineEntry {
    let date: Date
    let city: String
    let times: [(Prayer, String)]
    let next: Prayer
    let nextAt: Date
}

struct PrayerProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        Self.entry(at: Date(), city: PrayerCity.all[0])
    }

    func snapshot(for configuration: PrayerWidgetIntent, in context: Context) async -> PrayerEntry {
        Self.entry(at: Date(), city: Self.city(configuration))
    }

    func timeline(for configuration: PrayerWidgetIntent, in context: Context) async -> Timeline<PrayerEntry> {
        let city = Self.city(configuration)
        let zone = TimeZone(identifier: city.zone) ?? .current
        var cal = Calendar(identifier: .gregorian); cal.timeZone = zone
        let now = Date()
        var dates = [now]
        for back in 0...1 {
            guard let day = cal.date(byAdding: .day, value: back, to: now) else { continue }
            let t = NextStepProvider.times(city, zone, day)
            let start = cal.startOfDay(for: day)
            for p in Prayer.allCases where p.isPrayer {
                let at = start.addingTimeInterval(Double(PrayerTimes.displayMinute(t.hours(p))) * 60 + 5)
                if at > now { dates.append(at) }
            }
        }
        let entries = dates.sorted().prefix(8).map { Self.entry(at: $0, city: city) }
        return Timeline(entries: Array(entries), policy: .atEnd)
    }

    static func city(_ c: PrayerWidgetIntent) -> PrayerCity {
        c.city.flatMap { PrayerCity.named($0.id) } ?? PrayerCity.all[0]
    }

    static func entry(at date: Date, city: PrayerCity) -> PrayerEntry {
        let zone = TimeZone(identifier: city.zone) ?? .current
        var cal = Calendar(identifier: .gregorian); cal.timeZone = zone
        let t = NextStepProvider.times(city, zone, date)
        let tomorrowDay = cal.date(byAdding: .day, value: 1, to: date) ?? date
        let tomorrow = NextStepProvider.times(city, zone, tomorrowDay)
        let hm = cal.dateComponents([.hour, .minute], from: date)
        let minute = (hm.hour ?? 0) * 60 + (hm.minute ?? 0)
        let n = PrayerTimes.next(after: minute, today: t, tomorrow: tomorrow)
        let base = cal.startOfDay(for: n.isTomorrow ? tomorrowDay : date)
        let at = base.addingTimeInterval(Double(PrayerTimes.displayMinute((n.isTomorrow ? tomorrow : t).hours(n.prayer))) * 60)
        let list = Prayer.allCases.map { ($0, Num.time(t.hours($0))) }
        return PrayerEntry(date: date, city: city.name, times: list, next: n.prayer, nextAt: at)
    }
}

struct PrayerWidgetView: View {
    let entry: PrayerEntry
    @Environment(\.widgetFamily) private var family

    private var nextTime: String { entry.times.first { $0.0 == entry.next }?.1 ?? "" }

    var body: some View {
        Group {
            switch family {
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text("صلاة \(entry.next.name)").font(.ui(.headline)).lineLimit(1)
                    Text(entry.nextAt, style: .timer).font(.ui(.caption)).monospacedDigit()
                    Text(entry.city).font(.ui(.caption2)).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .accessoryInline:
                Text("\(entry.next.name) \(Num.digits(nextTime))")
            case .systemSmall:
                VStack(alignment: .leading, spacing: 6) {
                    badge
                    Spacer(minLength: 0)
                    Text(entry.next.name).font(.ui(.title2, .bold)).foregroundStyle(Brand.ink)
                    Text(Num.digits(nextTime)).font(.ui(.headline)).foregroundStyle(Brand.primaryInk)
                    Text(entry.nextAt, style: .timer).font(.ui(.caption)).foregroundStyle(Brand.muted).monospacedDigit()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            default:
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        badge
                        Spacer()
                        Text(entry.nextAt, style: .timer).font(.ui(.caption, .semibold))
                            .foregroundStyle(Brand.primaryInk).monospacedDigit()
                            .multilineTextAlignment(.trailing).frame(maxWidth: 90, alignment: .trailing)
                    }
                    HStack(spacing: 4) {
                        ForEach(entry.times, id: \.0) { item in
                            let p = item.0, time = item.1
                            let on = p == entry.next
                            VStack(spacing: 3) {
                                Text(p.name).font(.ui(.caption2, on ? .bold : .regular)).lineLimit(1).minimumScaleFactor(0.8)
                                Text(Num.digits(time)).font(.ui(.caption, .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                            }
                            .foregroundStyle(on ? Color.white : (p.isPrayer ? Brand.ink : Brand.muted))
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                            .background(on ? AnyShapeStyle(Brand.green) : AnyShapeStyle(Brand.surface2),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .widgetURL(URL(string: "ayattla://tools/prayer-times"))
        .containerBackground(for: .widget) { Brand.surface }
    }

    private var badge: some View {
        Text(entry.city)
            .font(.ui(.caption, .semibold)).foregroundStyle(Brand.primaryInk).lineLimit(1)
            .padding(.horizontal, 10).padding(.vertical, 4).background(Brand.tint, in: Capsule())
    }
}

struct PrayerTimesWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "PrayerTimes", intent: PrayerWidgetIntent.self, provider: PrayerProvider()) {
            PrayerWidgetView(entry: $0)
        }
        .configurationDisplayName("مواقيت الصلاة")
        .description("الصلاة القادمة مع عداد، ومواقيت اليوم")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}
