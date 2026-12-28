import Foundation

public enum DesignFile {
    public static func read(_ url: URL, limits: Limits = Limits()) throws -> Design {
        guard limits.bytes >= 0, limits.bytes < Int.max else { throw DecodeError.limit }
        let handle = try FileHandle(forReadingFrom:url)
        defer { try? handle.close() }
        var data = Data()
        while true {
            try Task.checkCancellation()
            let remaining = limits.bytes - data.count
            let chunk = try handle.read(upToCount:min(64 * 1024, remaining + 1)) ?? Data()
            if chunk.isEmpty { break }
            guard chunk.count <= remaining else { throw DecodeError.limit }
            data.append(chunk)
        }
        return try Decoder.decode(data,filename:url.lastPathComponent,limits:limits)
    }
    public static func readAsync(_ url: URL, limits: Limits = Limits()) async throws -> Design {
        let task = Task.detached(priority:.userInitiated) { try read(url,limits:limits) }
        return try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            task.cancel()
        }
    }
}
