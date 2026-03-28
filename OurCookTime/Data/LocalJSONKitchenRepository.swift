import Foundation

actor LocalJSONKitchenRepository: KitchenRepository {
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func load() async throws -> HouseholdSnapshot {
        let url = try storageURL()
        if !FileManager.default.fileExists(atPath: url.path) {
            let seeded = DemoSeed.snapshot()
            try persist(seeded, to: url)
            return seeded
        }

        let data = try Data(contentsOf: url)
        return try decoder.decode(HouseholdSnapshot.self, from: data)
    }

    func save(_ snapshot: HouseholdSnapshot) async throws {
        let url = try storageURL()
        try persist(snapshot, to: url)
    }

    private func storageURL() throws -> URL {
        let supportURL = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let folderURL = supportURL.appendingPathComponent("OurCookTime", isDirectory: true)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        return folderURL.appendingPathComponent("household.json")
    }

    private func persist(_ snapshot: HouseholdSnapshot, to url: URL) throws {
        let data = try encoder.encode(snapshot)
        try data.write(to: url, options: .atomic)
    }
}
