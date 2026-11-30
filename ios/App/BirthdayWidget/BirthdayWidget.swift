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
        // Refresh automatically at midnight so "Demain !" updates daily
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
            updatedAt: "--:--:--"
        )
    }
}

struct BirthdayWidgetEntryView: View {
    var entry: Provider.Entry

    private var nameColumnWidth: CGFloat {
        let maxChars = entry.payload.rows.map { $0.name.count }.max() ?? 6
        let clamped = min(max(maxChars, 5), 14)
        return CGFloat(clamped) * 8.6 + 8
    }

    private var rowFontSize: CGFloat {
        entry.payload.rows.count >= 5 ? 13.5 : (entry.payload.rows.count == 4 ? 14.5 : 15.5)
    }

    private var rowVerticalPadding: CGFloat {
        entry.payload.rows.count >= 5 ? 3.0 : (entry.payload.rows.count == 4 ? 4.5 : 6.0)
    }

    var body: some View {
        VStack(spacing: 2) {
            Spacer(minLength: 0)
            ForEach(entry.payload.rows) { row in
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
                .foregroundColor(isToday ? Color(red: 0.44, green: 0.25, blue: 0.07) : (isPast ? Color.black.opacity(0.55) : .black))
                .padding(.vertical, rowVerticalPadding)
                .padding(.horizontal, 6)
                .background(
                    Group {
                        if isToday {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(red: 0.99, green: 0.88, blue: 0.28))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color(red: 0.91, green: 0.70, blue: 0.03), lineWidth: 1.5)
                                )
                        }
                    }
                )
                .overlay(
                    VStack {
                        if isNext {
                            Rectangle().frame(height: 1.5).foregroundColor(.blue)
                            Spacer()
                            Rectangle().frame(height: 1.5).foregroundColor(.blue)
                        }
                    }
                )
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .containerBackground(for: .widget) {
            Color(red: 1.0, green: 0.976, blue: 0.765)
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
