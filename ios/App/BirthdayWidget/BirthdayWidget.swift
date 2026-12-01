import WidgetKit
import SwiftUI

struct WidgetRow: Codable, Identifiable {
    var id: String { name + date }
    let type: String
    let name: String
    let date: String
    let age: String
}

struct WidgetPayload: Codable {
    let rows: [WidgetRow]
    let updatedAt: String
    let theme: String?
}

struct WidgetPalette {
    let bg: Color
    let text: Color
    let sep: Color
    let past: Color
    let todayBg: Color
    let todayText: Color
    let todayBorder: Color

    static func forTheme(_ themeName: String?, colorScheme: ColorScheme) -> WidgetPalette {
        switch themeName ?? "yellow" {
        case "system":
            if colorScheme == .dark {
                return WidgetPalette(
                    bg: Color(red: 0.11, green: 0.11, blue: 0.118),
                    text: Color(red: 0.949, green: 0.949, blue: 0.969),
                    sep: Color.white.opacity(0.16),
                    past: Color(red: 0.596, green: 0.596, blue: 0.616),
                    todayBg: Color(red: 0.039, green: 0.145, blue: 0.251),
                    todayText: Color(red: 0.376, green: 0.647, blue: 0.980),
                    todayBorder: Color(red: 0.231, green: 0.510, blue: 0.965)
                )
            } else {
                return WidgetPalette(
                    bg: Color.white,
                    text: Color(red: 0.11, green: 0.11, blue: 0.118),
                    sep: Color(red: 0.235, green: 0.235, blue: 0.263).opacity(0.18),
                    past: Color(red: 0.557, green: 0.557, blue: 0.576),
                    todayBg: Color(red: 0.933, green: 0.965, blue: 1.0),
                    todayText: Color(red: 0.0, green: 0.478, blue: 1.0),
                    todayBorder: Color(red: 0.0, green: 0.478, blue: 1.0)
                )
            }
        case "blue":
            return WidgetPalette(
                bg: Color(red: 0.878, green: 0.949, blue: 0.996),
                text: Color(red: 0.047, green: 0.290, blue: 0.431),
                sep: Color(red: 0.008, green: 0.518, blue: 0.780).opacity(0.28),
                past: Color(red: 0.012, green: 0.412, blue: 0.631),
                todayBg: Color(red: 0.729, green: 0.902, blue: 0.992),
                todayText: Color(red: 0.047, green: 0.290, blue: 0.431),
                todayBorder: Color(red: 0.008, green: 0.518, blue: 0.780)
            )
        case "mint":
            return WidgetPalette(
                bg: Color(red: 0.863, green: 0.988, blue: 0.906),
                text: Color(red: 0.078, green: 0.325, blue: 0.176),
                sep: Color(red: 0.086, green: 0.639, blue: 0.290).opacity(0.28),
                past: Color(red: 0.082, green: 0.502, blue: 0.239),
                todayBg: Color(red: 0.733, green: 0.969, blue: 0.816),
                todayText: Color(red: 0.078, green: 0.325, blue: 0.176),
                todayBorder: Color(red: 0.086, green: 0.639, blue: 0.290)
            )
        case "lavender":
            return WidgetPalette(
                bg: Color(red: 0.953, green: 0.910, blue: 1.0),
                text: Color(red: 0.345, green: 0.110, blue: 0.529),
                sep: Color(red: 0.576, green: 0.200, blue: 0.918).opacity(0.25),
                past: Color(red: 0.494, green: 0.133, blue: 0.808),
                todayBg: Color(red: 0.914, green: 0.835, blue: 1.0),
                todayText: Color(red: 0.345, green: 0.110, blue: 0.529),
                todayBorder: Color(red: 0.576, green: 0.200, blue: 0.918)
            )
        case "dark":
            return WidgetPalette(
                bg: Color(red: 0.11, green: 0.11, blue: 0.118),
                text: Color(red: 0.949, green: 0.949, blue: 0.969),
                sep: Color.white.opacity(0.16),
                past: Color(red: 0.596, green: 0.596, blue: 0.616),
                todayBg: Color(red: 0.227, green: 0.188, blue: 0.0),
                todayText: Color(red: 1.0, green: 0.839, blue: 0.039),
                todayBorder: Color(red: 1.0, green: 0.839, blue: 0.039)
            )
        default: // "yellow"
            return WidgetPalette(
                bg: Color(red: 1.0, green: 0.976, blue: 0.765),
                text: Color(red: 0.11, green: 0.11, blue: 0.118),
                sep: Color.blue.opacity(0.35),
                past: Color.black.opacity(0.55),
                todayBg: Color(red: 0.99, green: 0.88, blue: 0.28),
                todayText: Color(red: 0.44, green: 0.25, blue: 0.07),
                todayBorder: Color(red: 0.91, green: 0.70, blue: 0.03)
            )
        }
    }
}

struct BirthdayEntry: TimelineEntry {
    let date: Date
    let payload: WidgetPayload
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> BirthdayEntry {
        BirthdayEntry(date: Date(), payload: samplePayload())
    }

    func getSnapshot(in context: Context, completion: @escaping (BirthdayEntry) -> ()) {
        completion(BirthdayEntry(date: Date(), payload: loadPayload()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BirthdayEntry>) -> ()) {
        let entry = BirthdayEntry(date: Date(), payload: loadPayload())
        let nextMidnight = Calendar.current.startOfDay(for: Date().addingTimeInterval(86400))
        let timeline = Timeline(entries: [entry], policy: .after(nextMidnight))
        completion(timeline)
    }

    private func loadPayload() -> WidgetPayload {
        if let defaults = UserDefaults(suiteName: "group.com.sebnoel.birthdays"),
           let jsonString = defaults.string(forKey: "widgetData"),
           let data = jsonString.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(WidgetPayload.self, from: data),
           !decoded.rows.isEmpty {
            return decoded
        }
        return samplePayload()
    }

    private func samplePayload() -> WidgetPayload {
        WidgetPayload(
            rows: [
                WidgetRow(type: "past", name: "Alexandra", date: "12 novembre", age: "57 ans"),
                WidgetRow(type: "next", name: "Mathilde", date: "Demain !", age: "24 ans"),
                WidgetRow(type: "future", name: "Romain", date: "7 décembre", age: "22 ans")
            ],
            updatedAt: "--:--:--",
            theme: "yellow"
        )
    }
}

struct BirthdayWidgetEntryView: View {
    var entry: Provider.Entry
    @Environment(\.colorScheme) var colorScheme

    private var palette: WidgetPalette {
        WidgetPalette.forTheme(entry.payload.theme, colorScheme: colorScheme)
    }

    private var nameColumnWidth: CGFloat {
        let maxChars = entry.payload.rows.map { $0.name.count }.max() ?? 6
        let clamped = min(max(maxChars, 5), 14)
        return CGFloat(clamped) * 8.6 + 8
    }

    private var rowFontSize: CGFloat {
        entry.payload.rows.count >= 5 ? 14.0 : (entry.payload.rows.count == 4 ? 14.8 : 15.5)
    }

    var body: some View {
        let rows = entry.payload.rows
        let colors = palette

        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                let isToday = row.type == "today"
                let isNext = row.type == "next"
                let isPast = row.type == "past"

                HStack(spacing: 6) {
                    Text(row.name)
                        .lineLimit(1)
                        .frame(width: nameColumnWidth, alignment: .leading)
                    Text(row.date)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .center)
                    Text(row.age)
                        .lineLimit(1)
                        .frame(minWidth: 52, alignment: .trailing)
                }
                .font(.system(size: rowFontSize, weight: (isToday || isNext) ? .bold : .regular))
                .italic(isPast)
                .foregroundColor(isToday ? colors.todayText : (isPast ? colors.past : colors.text))
                .padding(.horizontal, 6)
                .frame(maxHeight: .infinity)
                .background(
                    Group {
                        if isToday {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(colors.todayBg)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(colors.todayBorder, lineWidth: 1.5)
                                )
                                .padding(.vertical, 1.5)
                        }
                    }
                )

                if index < rows.count - 1 {
                    let nextRow = rows[index + 1]
                    if !isToday && nextRow.type != "today" {
                        Rectangle()
                            .fill(colors.sep)
                            .frame(height: 0.75)
                            .padding(.horizontal, 6)
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 10)
        .containerBackground(for: .widget) {
            colors.bg
        }
    }
}

struct BirthdayWidget: Widget {
    let kind: String = "BirthdayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            BirthdayWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Anniversaires")
        .description("Affiche les prochains anniversaires.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}
