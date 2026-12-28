import Testing
import Foundation
@testable import EmbroideryCore

@Test func dstMovement() throws {
    var bytes = Array("LA:Test\rST:      2\r".utf8)
    bytes += Array(repeating: 32, count: 512 - bytes.count)
    bytes += [0x01,0,0x03, 0x00,0,0x03, 0,0,0xF3]
    let d = try Decoder.decode(Data(bytes), filename: "test.dst")
    #expect(d.needleCount == 2)
    #expect(d.bounds.width == 0.1)
}
@Test func rejectsShortFiles() {
    #expect(throws: (any Error).self) { try Decoder.decode(Data(), filename: "x.dst") }
}
@Test func deterministicMalformedInputs() {
    var seed: UInt64 = 123
    for _ in 0..<200 {
        var bytes: [UInt8] = []
        for _ in 0..<600 {
            seed = 2862933555777941757 &* seed &+ 3037000493
            bytes.append(UInt8(truncatingIfNeeded:seed >> 32))
        }
        for ext in ["dst","pes","jef"] {
            _ = try? Decoder.decode(Data(bytes), filename:"fuzz." + ext, limits:Limits(bytes:1000,stitches:1000))
        }
    }
}
@Test func referenceFixtures() throws {
    let root = URL(fileURLWithPath:#filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Fixtures")
    for ext in ["dst","pes","jef"] {
        let file = root.appendingPathComponent(ext.uppercased()).appendingPathComponent("square." + ext)
        print("Fixture:", ext)
        let d = try Decoder.decode(Data(contentsOf:file),filename:file.lastPathComponent)
        #expect(d.bounds.width == 10)
        #expect(d.bounds.height == 10)
        #expect(d.needleCount == 6)
        #expect(d.colorChanges == 1)
    }
}
@Test func limitsRejectExcess() throws {
    let root = URL(fileURLWithPath:#filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let data = try Data(contentsOf:root.appendingPathComponent("Fixtures/DST/square.dst"))
    #expect(throws: DecodeError.self) { try Decoder.decode(data,filename:"square.dst",limits:Limits(stitches:2)) }
    #expect(throws: DecodeError.self) { try Decoder.decode(data,filename:"square.dst",limits:Limits(bytes:10)) }
}
@Test func decoderBenchmark() throws {
    guard ProcessInfo.processInfo.environment["HOOP_BENCHMARK"] == "1" else { return }
    var bytes = Array("LA:Benchmark\r".utf8)
    bytes += Array(repeating:32,count:512-bytes.count)
    for _ in 0..<100_000 { bytes += [0x01,0,0x03] }
    bytes += [0,0,0xF3]
    let data = Data(bytes)
    let clock = ContinuousClock()
    let elapsed = try clock.measure {
        let d = try Decoder.decode(data,filename:"bench.dst")
        #expect(d.needleCount == 100_000)
    }
    print("100,000 stitch decode: \(elapsed)")
}
