import Foundation

public enum Format: String, Sendable, Codable { case dst, pes, jef }
public enum Operation: String, Sendable, Codable { case stitch, jump, trim, colorChange, stop, end, unknown }
public struct Stitch: Sendable, Codable {
    public let x: Int
    public let y: Int
    public let operation: Operation
}
public struct Design: Sendable {
    public let format: Format
    public let version: String?
    public let name: String
    public let stitches: [Stitch]
    public let paletteIndices: [Int]
    public let embeddedThreads: [ThreadColor]
    public let warnings: [String]
    public let declaredStitches: Int?
    public let needleCount: Int
    public let colorChanges: Int
    public let jumps: Int
    public let trims: Int
    public let bounds: Bounds
    public let blockStitchCounts: [Int]
    init(format: Format, version: String?, name: String, stitches: [Stitch], paletteIndices: [Int],
         embeddedThreads: [ThreadColor], warnings: [String], declaredStitches: Int?) {
        self.format = format; self.version = version; self.name = name; self.stitches = stitches
        self.paletteIndices = paletteIndices; self.embeddedThreads = embeddedThreads
        self.warnings = warnings; self.declaredStitches = declaredStitches
        var b = Bounds(), needles = 0, changes = 0, jumps = 0, trims = 0, counts = [0]
        for s in stitches {
            switch s.operation {
            case .stitch: needles += 1; counts[counts.count-1] += 1
            case .jump: jumps += 1
            case .trim: trims += 1
            case .colorChange: changes += 1; counts.append(0)
            default: break
            }
            if s.operation == .stitch || s.operation == .jump {
                b.minX = min(b.minX,s.x); b.maxX = max(b.maxX,s.x)
                b.minY = min(b.minY,s.y); b.maxY = max(b.maxY,s.y)
            }
        }
        needleCount = needles; colorChanges = changes; self.jumps = jumps
        self.trims = trims; bounds = b; blockStitchCounts = counts
    }
}
public struct Bounds: Sendable {
    public var minX = 0, maxX = 0, minY = 0, maxY = 0
    public init() {}
    public var width: Double { Double(maxX - minX) / 10 }
    public var height: Double { Double(maxY - minY) / 10 }
}
public enum DecodeError: Error, LocalizedError {
    case unsupported, corrupt(String), limit
    public var errorDescription: String? {
        switch self {
        case .unsupported: "Unsupported embroidery format or version."
        case .corrupt(let reason): reason
        case .limit: "File exceeds the configured safety limit."
        }
    }
}
public struct Limits: Sendable {
    public var bytes: Int
    public var stitches: Int
    public init(bytes: Int = 64 * 1024 * 1024, stitches: Int = 2_000_000) {
        self.bytes = bytes; self.stitches = stitches
    }
}
private struct Reader {
    let bytes: [UInt8]
    var pos = 0
    mutating func byte() throws -> Int {
        guard pos >= 0 && pos < bytes.count else { throw DecodeError.corrupt("Truncated file.") }
        defer { pos += 1 }
        return Int(bytes[pos])
    }
    mutating func skip(_ count: Int) throws {
        guard count >= 0, pos <= bytes.count - count else { throw DecodeError.corrupt("Truncated header.") }
        pos += count
    }
    mutating func pascal() throws -> String {
        let count = try byte()
        guard pos <= bytes.count - count else { throw DecodeError.corrupt("Truncated string.") }
        let value = string(pos..<(pos+count))
        pos += count
        return value
    }
    mutating func le16() throws -> Int {
        let lo = try byte()
        return lo | (try byte()) << 8
    }
    func le32(_ at: Int) throws -> Int {
        guard at >= 0 && at <= bytes.count - 4 else { throw DecodeError.corrupt("Invalid header offset.") }
        return (0..<4).reduce(0) { $0 | Int(bytes[at + $1]) << (8 * $1) }
    }
    func string(_ range: Range<Int>) -> String {
        guard range.lowerBound >= 0 && range.upperBound <= bytes.count else { return "" }
        return String(decoding: bytes[range], as: UTF8.self)
    }
}
public enum Decoder {
    public static func decode(_ data: Data, filename: String, limits: Limits = Limits()) throws -> Design {
        guard data.count <= limits.bytes, limits.stitches > 0 else { throw DecodeError.limit }
        guard let format = Format(rawValue: URL(fileURLWithPath: filename).pathExtension.lowercased()) else { throw DecodeError.unsupported }
        var r = Reader(bytes: Array(data))
        var result: [Stitch] = [], palette: [Int] = [], warnings: [String] = [], threads: [ThreadColor] = []
        var x = 0, y = 0, name = URL(fileURLWithPath: filename).deletingPathExtension().lastPathComponent
        var version: String?, declared: Int?
        func append(_ op: Operation, _ dx: Int = 0, _ dy: Int = 0) throws {
            guard result.count < limits.stitches else { throw DecodeError.limit }
            if result.count % 4096 == 0 { try Task.checkCancellation() }
            x += dx; y += dy
            result.append(Stitch(x: x, y: y, operation: op))
        }
        switch format {
        case .dst:
            guard r.bytes.count >= 512 else { throw DecodeError.corrupt("Missing DST header.") }
            let header = r.string(0..<512)
            for line in header.components(separatedBy: .newlines) {
                if line.hasPrefix("LA:") {
                    let n = String(line.dropFirst(3)).trimmingCharacters(in: .whitespacesAndNewlines)
                    if !n.isEmpty { name = n }
                }
                if line.hasPrefix("ST:") { declared = Int(line.dropFirst(3).trimmingCharacters(in: .whitespacesAndNewlines)) }
            }
            if !header.hasPrefix("LA:") { warnings.append("Nonstandard DST header.") }
            r.pos = 512
            var ended = false, sequin = false
            while r.pos < r.bytes.count {
                let a = try r.byte(), b = try r.byte(), c = try r.byte()
                func bit(_ v: Int, _ n: Int) -> Int { (v >> n) & 1 }
                let dx = (bit(c,2)-bit(c,3))*81 + (bit(b,2)-bit(b,3))*27 + (bit(a,2)-bit(a,3))*9 + (bit(b,0)-bit(b,1))*3 + bit(a,0)-bit(a,1)
                let dy = -((bit(c,5)-bit(c,4))*81 + (bit(b,5)-bit(b,4))*27 + (bit(a,5)-bit(a,4))*9 + (bit(b,7)-bit(b,6))*3 + bit(a,7)-bit(a,6))
                if c & 0xF3 == 0xF3 { try append(.end); ended = true; break }
                if c & 0xC3 == 0xC3 { try append(.colorChange, dx, dy) }
                else if c & 0x43 == 0x43 { sequin.toggle(); try append(.unknown, dx, dy); if !warnings.contains("Sequin commands are unsupported.") { warnings.append("Sequin commands are unsupported.") } }
                else if c & 0x83 == 0x83 { try append(sequin ? .unknown : .jump, dx, dy) }
                else { try append(.stitch, dx, dy) }
            }
            if !ended { warnings.append("Missing end marker.") }
        case .jef:
            let offset = try r.le32(0), count = try r.le32(24)
            guard count <= 4096, offset >= 116 + count * 4, offset <= r.bytes.count else { throw DecodeError.corrupt("Invalid JEF header or palette offset.") }
            for i in 0..<count { palette.append(try r.le32(116 + i * 4)) }
            r.pos = offset
            var ended = false
            func signed(_ n: Int) -> Int { n >= 128 ? n - 256 : n }
            while r.pos < r.bytes.count {
                let a = try r.byte(), b = try r.byte()
                if a != 0x80 { try append(.stitch, signed(a), -signed(b)); continue }
                if b == 0x10 { try append(.end); ended = true; break }
                let dx = signed(try r.byte()), dy = -signed(try r.byte())
                switch b {
                case 0x02: try append(.jump, dx, dy)
                case 0x01: try append(.colorChange)
                case 0x10: try append(.end); ended = true
                default: try append(.unknown, dx, dy); if !warnings.contains("Unsupported JEF control.") { warnings.append("Unsupported JEF control.") }
                }
                if ended { break }
            }
            if !ended { warnings.append("Missing end marker.") }
        case .pes:
            version = r.string(0..<8)
            guard let v = version, ["#PES0001","#PES0020","#PES0022","#PES0030","#PES0040","#PES0050","#PES0055","#PES0056","#PES0060","#PES0070","#PES0080","#PES0090","#PES0100"].contains(v) else { throw DecodeError.unsupported }
            let offset = try r.le32(8)
            guard offset >= 12, offset <= r.bytes.count - 530,
                  r.string(offset..<(offset+3)) == "LA:" else { throw DecodeError.corrupt("Invalid embedded PEC block.") }
            let p = offset - 8
            if let v = version, let number = Int(v.suffix(4)), number >= 40 {
                var header = r
                header.pos = 12
                do {
                    try header.skip(4)
                    let title = try header.pascal()
                    if !title.isEmpty { name = title }
                    for _ in 0..<4 { _ = try header.pascal() }
                    if number >= 90 {
                        try header.skip(14)
                        _ = try header.pascal()
                        try header.skip(number >= 100 ? 38 : 30)
                    } else if number >= 50 {
                        try header.skip(number >= 80 ? 38 : number >= 60 ? 36 : 24)
                    }
                    if number >= 50 {
                        _ = try header.pascal()
                        try header.skip(number >= 90 ? 34 : number >= 80 ? 26 : 24)
                        let fills = try header.le16(), motifs = try header.le16(), feathers = try header.le16()
                        if fills == 0 && motifs == 0 && feathers == 0 {
                            let count = try header.le16()
                            guard count <= 256 else { throw DecodeError.corrupt("Invalid PES thread count.") }
                            for _ in 0..<count {
                                let catalog = try header.pascal()
                                let rgb = (try header.byte()) << 16 | (try header.byte()) << 8 | (try header.byte())
                                try header.skip(5)
                                let description = try header.pascal()
                                _ = try header.pascal()
                                _ = try header.pascal()
                                threads.append(ThreadColor(rgb:UInt32(rgb),name:description.isEmpty ? catalog : description))
                            }
                        }
                    }
                } catch {
                    threads = []
                    warnings.append("PES thread header could not be read.")
                }
            }
            let label = r.string((p+11)..<(p+27)).trimmingCharacters(in: .whitespacesAndNewlines)
            if !label.isEmpty { name = label }
            let count = Int(r.bytes[p+56]) + 1
            guard count <= 256 else { throw DecodeError.corrupt("Invalid PEC palette.") }
            palette = r.bytes[(p+57)..<(p+57+count)].map(Int.init)
            let block = p + 522
            let length = Int(r.bytes[block]) | Int(r.bytes[block+1]) << 8 | Int(r.bytes[block+2]) << 16
            guard length >= 16, length <= r.bytes.count - block else { throw DecodeError.corrupt("Invalid PEC stitch length.") }
            let end = block + length
            r.pos = block + 14
            var ended = false
            func sign(_ n: Int, _ bits: Int) -> Int { n >= (1 << (bits-1)) ? n - (1 << bits) : n }
            while r.pos < end {
                let a = try r.byte(), b = try r.byte()
                if a == 0xFF && b == 0 { try append(.end); ended = true; break }
                if a == 0xFE && b == 0xB0 { _ = try r.byte(); try append(.colorChange); continue }
                var jump = false, trim = false
                func long(_ hi: Int, _ lo: Int) -> Int {
                    jump = jump || hi & 0x10 != 0; trim = trim || hi & 0x20 != 0
                    return sign((hi & 15) << 8 | lo, 12)
                }
                let dx: Int
                var ybyte: Int
                if a & 0x80 != 0 { dx = long(a,b); ybyte = try r.byte() }
                else { dx = sign(a,7); ybyte = b }
                let dy: Int
                if ybyte & 0x80 != 0 { dy = long(ybyte,try r.byte()) }
                else { dy = sign(ybyte,7) }
                if trim { try append(.trim) }
                try append(jump || trim ? .jump : .stitch, dx, dy)
                guard r.pos <= end else { throw DecodeError.corrupt("PEC record exceeds block.") }
            }
            if !ended { warnings.append("Missing PEC end marker.") }
            if !threads.isEmpty && threads.count < palette.count {
                threads = []
                warnings.append("PES thread mapping is ambiguous; using the PEC chart.")
            }
        }
        if let declared, declared != result.filter({ $0.operation == .stitch }).count {
            warnings.append("Declared stitch count differs from the decoded needle count.")
        }
        return Design(format: format, version: version, name: name, stitches: result, paletteIndices: palette, embeddedThreads: threads, warnings: warnings, declaredStitches: declared)
    }
}
