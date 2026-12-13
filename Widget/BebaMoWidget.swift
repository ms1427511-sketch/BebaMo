import WidgetKit
import SwiftUI

struct MoodEntry: TimelineEntry {
    var date: Date
    var name: String
    var status: Status?
    var connected: Bool
    var offline = false
}
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> MoodEntry {
        MoodEntry(date: Date(), name: "Beba", status: Status(mood: .missingYou, message: "You’re my favourite place. ♡", date: Date()), connected: true)
    }
    func getSnapshot(in context: Context, completion: @escaping (MoodEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : cached())
    }
    func cached(offline: Bool = false) -> MoodEntry {
        let partner = Local.person?.partner ?? .beba
        return MoodEntry(date: Date(), name: partner.name, status: Local.status(partner), connected: Local.location != nil, offline: offline)
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<MoodEntry>) -> Void) {
        Task {
            var offline = false
            if let location = Local.location {
                do { Local.cache(try await CloudStore().fetch(location)) } catch { offline = true }
            }
            // A request, not a refresh guarantee. Keep requests conservative.
            completion(Timeline(entries: [cached(offline: offline)], policy: .after(Date().addingTimeInterval(30 * 60))))
        }
    }
}
struct MoodWidgetView: View {
    let entry: MoodEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(entry.name).font(.system(.headline, design: .serif))
                Spacer()
                Image(systemName: "heart.fill").foregroundStyle(Color.rose)
            }
            if let status = entry.status {
                HStack(spacing: 8) { Text(status.mood.emoji).font(.title); Text(status.mood.title).font(.headline) }
                Text(status.message.isEmpty ? Config.text("Thinking of you ♡", "بفكر فيك ♡") : status.message)
                    .font(.system(.subheadline, design: .serif)).lineLimit(2)
                Spacer(minLength: 0)
                HStack(spacing: 4) {
                    if entry.offline { Image(systemName: "icloud.slash") }
                    Text(Config.text("Updated", "آخر تحديث")); Text(status.date, style: .relative)
                }.font(.caption2).foregroundStyle(.secondary)
            } else {
                Text("♡").font(.largeTitle).foregroundStyle(Color.rose)
                Text(entry.connected ? Config.text("Waiting for a little hello…", "مستنيين أول رسالة…") : Config.text("Tap to connect your hearts.", "اضغط عشان تربط قلوبكم."))
                    .font(.subheadline)
            }
        }.foregroundStyle(Color.cocoa)
        .containerBackground(Color.cream, for: .widget)
        .environment(\.layoutDirection, Config.arabic ? .rightToLeft : .leftToRight)
        .environment(\.locale, Locale(identifier: Config.arabic ? "ar" : "en"))
    }
}
@main struct BebaMoWidget: Widget {
    let kind = "BebaMoMood"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { MoodWidgetView(entry: $0) }
            .configurationDisplayName("Beba + Mo")
            .description("Your favourite person, a little closer. / شريكك أقرب ليك")
            .supportedFamilies([.systemMedium])
    }
}
