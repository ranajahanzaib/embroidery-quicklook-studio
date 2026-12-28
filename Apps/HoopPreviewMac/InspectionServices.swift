import AppKit
import CoreSpotlight
import UniformTypeIdentifiers
import EmbroideryCore
import EmbroideryRendering

@MainActor enum InspectionServices {
    static let searchIndex = CSSearchableIndex(name:"HoopPreviewDesigns",protectionClass:.complete)
    static func clearIndex() {
        searchIndex.deleteSearchableItems(withDomainIdentifiers:["hooppreview.designs"]) { error in
            if let error { NSLog("Spotlight clearing failed: %@",error.localizedDescription) }
        }
    }
    static func index(_ design: Design, url: URL) {
        let attributes = CSSearchableItemAttributeSet(contentType: .content)
        attributes.title = design.name
        attributes.contentDescription = "\(design.format.rawValue.uppercased()) · \(design.bounds.width) × \(design.bounds.height) mm · \(design.needleCount) stitches"
        attributes.contentURL = url
        attributes.keywords = ["Embroidery", design.format.rawValue]
        let item = CSSearchableItem(uniqueIdentifier:url.absoluteString,domainIdentifier:"hooppreview.designs",attributeSet:attributes)
        searchIndex.indexSearchableItems([item]) { error in
            if let error { NSLog("Spotlight indexing failed: %@",error.localizedDescription) }
        }
    }
    static func export(_ d: Design, source: URL?, kind: Int) throws {
        let panel = NSSavePanel()
        let formats: [UTType] = [.png,.pdf,.commaSeparatedText,.json]
        guard formats.indices.contains(kind) else { return }
        panel.allowedContentTypes = [formats[kind]]
        panel.nameFieldStringValue = d.name
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard url.resolvingSymlinksInPath().standardizedFileURL != source?.resolvingSymlinksInPath().standardizedFileURL else { throw DecodeError.corrupt("The source file cannot be overwritten.") }
        let data: Data
        switch kind {
        case 0:
            guard let ctx = CGContext(data:nil,width:2000,height:1600,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else { throw DecodeError.corrupt("Image unavailable.") }
            let rect = CGRect(x:0,y:0,width:2000,height:1600)
            ctx.setFillColor(CGColor(gray:0.08,alpha:1)); ctx.fill(rect)
            Renderer.draw(d,in:ctx,rect:rect)
            guard let image = ctx.makeImage(), let png = NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:]) else { throw DecodeError.corrupt("PNG unavailable.") }
            data = png
        case 1:
            let buffer = NSMutableData()
            guard let consumer = CGDataConsumer(data:buffer as CFMutableData) else { throw DecodeError.corrupt("PDF unavailable.") }
            var box = CGRect(x:0,y:0,width:612,height:792)
            guard let cg = CGContext(consumer:consumer,mediaBox:&box,nil) else { throw DecodeError.corrupt("PDF unavailable.") }
            cg.beginPDFPage(nil)
            let ns = NSGraphicsContext(cgContext:cg,flipped:false)
            NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = ns
            func line(_ s: String, _ y: CGFloat, _ size: CGFloat) {
                NSAttributedString(string:s,attributes:[.font:NSFont.systemFont(ofSize:size)]).draw(at:CGPoint(x:32,y:y))
            }
            line(d.name,744,22)
            Renderer.draw(d,in:cg,rect:CGRect(x:32,y:270,width:548,height:450))
            line("\(d.format.rawValue.uppercased()) · \(d.bounds.width) × \(d.bounds.height) mm",228,14)
            line("\(d.needleCount) stitches · \(d.jumps) jumps · \(d.colorChanges) color changes",202,14)
            line("Colors are approximate previews.",176,12)
            for (i,w) in d.warnings.prefix(6).enumerated() { line(w,150-CGFloat(i)*18,11) }
            NSGraphicsContext.restoreGraphicsState(); cg.endPDFPage(); cg.closePDF()
            data = buffer as Data
        case 2:
            var csv = "block,stitches,palette_index\n"
            var counts = [0]
            for s in d.stitches {
                if s.operation == .colorChange { counts.append(0) }
                if s.operation == .stitch { counts[counts.count-1] += 1 }
            }
            for (i,n) in counts.enumerated() {
                csv += "\(i+1),\(n),\(d.paletteIndices.indices.contains(i) ? String(d.paletteIndices[i]) : "")\n"
            }
            data = Data(csv.utf8)
        default:
            data = try JSONSerialization.data(withJSONObject:[
                "name":d.name,"format":d.format.rawValue,"widthMM":d.bounds.width,"heightMM":d.bounds.height,
                "stitches":d.needleCount,"jumps":d.jumps,"colorChanges":d.colorChanges,"warnings":d.warnings,
                "paletteIndices":d.paletteIndices
            ],options:[.prettyPrinted,.sortedKeys])
        }
        try data.write(to:url,options:.atomic)
    }
}
