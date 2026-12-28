import Foundation

struct SavedDesign: Codable {
    let bookmark: Data
    let name: String
    let favorite: Bool
}
@MainActor enum LocalLibrary {
    static var file: URL {
        let base = FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0]
        return base.appendingPathComponent("HoopPreview",isDirectory:true).appendingPathComponent("library-v1.json")
    }
    static func load() -> [SavedDesign] {
        guard let data = try? Data(contentsOf:file), let items = try? JSONDecoder().decode([SavedDesign].self,from:data) else { return [] }
        return items
    }
    static func save(_ items: [SavedDesign]) {
        do {
            try FileManager.default.createDirectory(at:file.deletingLastPathComponent(),withIntermediateDirectories:true)
            try JSONEncoder().encode(items).write(to:file,options:.atomic)
        } catch { NSLog("Unable to save local library: %@",error.localizedDescription) }
    }
    static func resolve(_ item: SavedDesign) -> URL? {
        var stale = false
        return try? URL(resolvingBookmarkData:item.bookmark,options:[.withSecurityScope,.withoutUI],relativeTo:nil,bookmarkDataIsStale:&stale)
    }
}
