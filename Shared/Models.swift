import Foundation
import SwiftUI
import CloudKit

// Values supplied by the same build settings in both targets.
enum Config {
    static var group: String { Bundle.main.object(forInfoDictionaryKey: "SharedGroup") as! String }
    static var containerID: String { Bundle.main.object(forInfoDictionaryKey: "CloudContainer") as! String }
    static var defaults: UserDefaults { UserDefaults(suiteName: group)! }
    static var arabic: Bool { Config.defaults.string(forKey: "language") == "ar" }
    static func text(_ en: String, _ ar: String) -> String { arabic ? ar : en }
}
extension Color {
    static let cream = Color(red: 0.98, green: 0.96, blue: 0.92)
    static let cocoa = Color(red: 0.30, green: 0.23, blue: 0.20)
    static let rose = Color(red: 0.69, green: 0.40, blue: 0.39)
}
enum Person: String, CaseIterable, Codable, Identifiable {
    case mo, beba
    var id: String { rawValue }
    var name: String { self == .mo ? "Mo" : "Beba" }
    var partner: Person { self == .mo ? .beba : .mo }
}
enum Mood: String, CaseIterable, Codable, Identifiable {
    case happy, sad, angry, stressed, tired, missingYou
    var id: String { rawValue }
    var emoji: String {
        switch self { case .happy: return "😊"; case .sad: return "🥺"; case .angry: return "😠"
        case .stressed: return "😵‍💫"; case .tired: return "😴"; case .missingYou: return "🥰" }
    }
    var title: String {
        switch self {
        case .happy: return Config.text("Happy", "مبسوط")
        case .sad: return Config.text("Sad", "زعلان")
        case .angry: return Config.text("Angry", "متعصب")
        case .stressed: return Config.text("Stressed", "متوتر")
        case .tired: return Config.text("Tired", "تعبان")
        case .missingYou: return Config.text("Missing you", "وحشتني")
        }
    }
}
struct Status: Codable {
    var mood: Mood
    var message: String
    var date: Date
}
struct BoardLocation: Codable {
    var recordName: String
    var zoneName: String
    var ownerName: String
    var shared: Bool
    var id: CKRecord.ID { CKRecord.ID(recordName: recordName,
        zoneID: CKRecordZone.ID(zoneName: zoneName, ownerName: ownerName)) }
    init(id: CKRecord.ID, shared: Bool) {
        recordName = id.recordName; zoneName = id.zoneID.zoneName
        ownerName = id.zoneID.ownerName; self.shared = shared
    }
}
enum Local {
    static func key(_ name: String) -> String { (Bundle.main.object(forInfoDictionaryKey: "CacheEnvironment") as? String ?? "Release") + "_" + name }
    static func read<T: Decodable>(_ key: String) -> T? {
        guard let data = Config.defaults.data(forKey: self.key(key)) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
    static func save<T: Encodable>(_ value: T, _ key: String) {
        if let data = try? JSONEncoder().encode(value) { Config.defaults.set(data, forKey: self.key(key)) }
    }
    static var location: BoardLocation? { read("board") }
    static var person: Person? { Person(rawValue: Config.defaults.string(forKey: "person") ?? "") }
    static func status(_ person: Person) -> Status? { read("status_" + person.rawValue) }
    static func cache(_ record: CKRecord) {
        for person in Person.allCases {
            let prefix = person.rawValue
            guard let raw = record[prefix + "Mood"] as? String, let mood = Mood(rawValue: raw),
                  let date = record[prefix + "Date"] as? Date else {
                Config.defaults.removeObject(forKey: key("status_" + prefix)); continue
            }
            save(Status(mood: mood, message: record[prefix + "Message"] as? String ?? "", date: date), "status_" + prefix)
        }
    }
}
