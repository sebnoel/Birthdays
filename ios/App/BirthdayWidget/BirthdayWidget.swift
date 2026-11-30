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

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            ForEach(entry.payload.rows) { row in
                HStack {
                    Text(row.name)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(row.date)
                        .frame(maxWidth: .infinity, alignment: .center)
                    Text(row.age)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .font(.system(size: 15, weight: row.type == "next" ? .bold : .regular))
                .italic(row.type == "past")
                .foregroundColor(row.type == "past" ? Color.black.opacity(0.55) : .black)
                .padding(.vertical, 6)
                .overlay(
                    VStack {
                        if row.type == "next" {
                            Rectangle().frame(height: 1.5).foregroundColor(.blue)
                            Spacer()
                            Rectangle().frame(height: 1.5).foregroundColor(.blue)
                        }
                    }
                )
            }
            Spacer(minLength: 4)
            HStack {
                Spacer()
                Text("Maj : \(entry.payload.updatedAt)")
                    .font(.system(size: 11))
                    .foregroundColor(Color.black.opacity(0.55))
            }
        }
        .padding(.horizontal, 4)
        .containerBackground(for: .widget) {
            Color(red: 1.0, green: 0.976, blue: 0.765) // Pastel yellow #FFF9C3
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
    }
}
