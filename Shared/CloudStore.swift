import Foundation
import CloudKit

enum BoardError: LocalizedError {
    case signIn, notConnected, invalidInvite, samePerson
    var errorDescription: String? {
        switch self {
        case .signIn: return Config.text("Sign in to iCloud in iPhone Settings first.", "سجّل دخول iCloud من إعدادات الآيفون أولاً.")
        case .notConnected: return Config.text("Connect your board first.", "اربط اللوحة أولاً.")
        case .invalidInvite: return Config.text("This invitation belongs to another app.", "الدعوة تخص تطبيقاً آخر.")
        case .samePerson: return Config.text("Your partner already chose this name. Choose the other name.", "شريكك اختار الاسم ده. اختار الاسم التاني.")
        }
    }
}
struct CloudStore {
    var container: CKContainer { CKContainer(identifier: Config.containerID) }
    func database(_ location: BoardLocation) -> CKDatabase {
        location.shared ? container.sharedCloudDatabase : container.privateCloudDatabase
    }
    func checkAccount() async throws {
        guard try await container.accountStatus() == .available else { throw BoardError.signIn }
    }
    func fetch(_ location: BoardLocation) async throws -> CKRecord {
        try await database(location).record(for: location.id)
    }
    // A deterministic ID restores the owner's board after reinstalling the app.
    func create(person: Person) async throws -> BoardLocation {
        try await checkAccount()
        let db = container.privateCloudDatabase
        let zone = CKRecordZone(zoneName: "BebaMoPrivate")
        _ = try await db.save(zone)
        let id = CKRecord.ID(recordName: "OurBoard", zoneID: zone.zoneID)
        do {
            let existing = try await db.record(for: id)
            if let owner = existing["ownerPerson"] as? String, owner != person.rawValue { throw BoardError.samePerson }
        } catch let error as CKError where error.code == .unknownItem {
            let record = CKRecord(recordType: "CoupleBoard", recordID: id)
            record["ownerPerson"] = person.rawValue as CKRecordValue
            // Initialize every field so deploying the development schema includes both people.
            for p in Person.allCases {
                record[p.rawValue + "Mood"] = "" as CKRecordValue
                record[p.rawValue + "Message"] = "" as CKRecordValue
                record[p.rawValue + "Date"] = Date() as CKRecordValue
            }
            _ = try await db.save(record)
        }
        return BoardLocation(id: id, shared: false)
    }
    func save(person: Person, mood: Mood, message: String, location: BoardLocation) async throws -> CKRecord {
        let record = try await fetch(location)
        record[person.rawValue + "Mood"] = mood.rawValue as CKRecordValue
        record[person.rawValue + "Message"] = String(message.prefix(160)) as CKRecordValue
        record[person.rawValue + "Date"] = Date() as CKRecordValue
        // Only our changed fields are sent: simultaneous partner edits are not overwritten.
        let result = try await database(location).modifyRecords(saving: [record], deleting: [], savePolicy: .changedKeys)
        guard let saved = result.saveResults[record.recordID] else { throw BoardError.notConnected }
        return try saved.get()
    }
    func share(_ location: BoardLocation) async throws -> CKShare {
        let record = try await fetch(location)
        if let reference = record.share {
            return try await database(location).record(for: reference.recordID) as! CKShare
        }
        let share = CKShare(rootRecord: record)
        share[CKShare.SystemFieldKey.title] = "Beba + Mo ♡" as CKRecordValue
        share.publicPermission = .none
        let result = try await database(location).modifyRecords(saving: [record, share], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
        for value in result.saveResults.values { _ = try value.get() }
        guard let saved = result.saveResults[share.recordID], let savedShare = try saved.get() as? CKShare else { throw BoardError.notConnected }
        return savedShare
    }
    func accept(_ metadata: CKShare.Metadata) async throws -> BoardLocation {
        guard metadata.containerIdentifier == Config.containerID else { throw BoardError.invalidInvite }
        _ = try await container.accept(metadata)
        return BoardLocation(id: metadata.rootRecordID, shared: true)
    }
}
