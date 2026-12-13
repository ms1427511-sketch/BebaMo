import SwiftUI
import CloudKit
import WidgetKit

@MainActor final class BoardModel: ObservableObject {
    static let shared = BoardModel()
    @Published var person = Local.person ?? .mo
    @Published var language = Config.defaults.string(forKey: "language") ?? "en"
    @Published var location = Local.location
    @Published var partnerStatus: Status?
    @Published var mood: Mood = .happy
    @Published var message = ""
    @Published var busy = false
    @Published var notice: String?
    @Published var isError = false
    @Published var share: CKShare?
    @Published var inviteURL = ""
    let cloud = CloudStore()
    var connected: Bool { location != nil }
    init() { loadCache() }
    func loadCache() {
        partnerStatus = Local.status(person.partner)
        if let mine = Local.status(person) { mood = mine.mood; message = mine.message }
    }
    func error(_ error: Error) {
        isError = true; notice = error.localizedDescription
    }
    func setLanguage(_ value: String) {
        language = value; Config.defaults.set(value, forKey: "language")
        WidgetCenter.shared.reloadAllTimelines()
    }
    func remember(_ location: BoardLocation) {
        self.location = location; Local.save(location, "board")
        Config.defaults.set(person.rawValue, forKey: "person")
    }
    func create() async {
        busy = true; defer { busy = false }
        do { remember(try await cloud.create(person: person)); await refresh(); loadCache() }
        catch { self.error(error) }
    }
    func refresh() async {
        guard let location else { return }
        do {
            let record = try await cloud.fetch(location)
            Local.cache(record); partnerStatus = Local.status(person.partner)
            WidgetCenter.shared.reloadAllTimelines()
        } catch { self.error(error) }
    }
    func send() async {
        guard let location else { return }
        busy = true; defer { busy = false }
        do {
            let record = try await cloud.save(person: person, mood: mood, message: message, location: location)
            Local.cache(record); partnerStatus = Local.status(person.partner)
            WidgetCenter.shared.reloadAllTimelines()
            isError = false; notice = Config.text("Saved ♡ Your partner’s widget will refresh when iOS allows.", "اتحفظت ♡ ويدجت شريكك هيتحدّث حسب توقيت iOS.")
        } catch { self.error(error) }
    }
    func invite() async {
        guard let location else { return }
        busy = true; defer { busy = false }
        do { share = try await cloud.share(location) } catch { self.error(error) }
    }
    func accept(_ metadata: CKShare.Metadata) async {
        busy = true; defer { busy = false }
        do {
            let location = try await cloud.accept(metadata)
            let record = try await cloud.fetch(location)
            // The invitee is always the other person, avoiding accidental duplicate profiles.
            if let owner = record["ownerPerson"] as? String, let ownerPerson = Person(rawValue: owner) { person = ownerPerson.partner }
            remember(location); Local.cache(record); loadCache()
            WidgetCenter.shared.reloadAllTimelines()
            isError = false; notice = Config.text("You’re connected ♡", "اتربطتوا ببعض ♡")
        } catch { self.error(error) }
    }
    func joinURL() async {
        guard let url = URL(string: inviteURL.trimmingCharacters(in: .whitespacesAndNewlines)), url.scheme == "https", url.host == "www.icloud.com" || url.host == "icloud.com" else {
            isError = true; notice = Config.text("Paste the iCloud invitation link.", "الصق رابط دعوة iCloud."); return
        }
        busy = true
        do { let metadata = try await cloud.container.shareMetadata(for: url); await accept(metadata) }
        catch { self.error(error) }
        busy = false
    }
}
