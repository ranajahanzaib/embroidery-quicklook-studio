import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers
import EmbroideryCore

public enum DesignExport {
    public enum Kind: String, CaseIterable, Sendable { case png, pdf, csv, json }
    public static func data(_ design: Design, kind: Kind) throws -> Data {
        let box = CGRect(x:0,y:0,width:1200,height:1000)
        switch kind {
        case .png:
            guard let cg = CGContext(data:nil,width:1200,height:1000,bitsPerComponent:8,bytesPerRow:0,
                space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else {
                throw DecodeError.corrupt("Unable to create image.")
            }
            cg.setFillColor(CGColor(gray:0.08,alpha:1)); cg.fill(box)
            Renderer.draw(design,in:cg,rect:box)
            guard let image = cg.makeImage() else { throw DecodeError.corrupt("Unable to create image.") }
            let data = NSMutableData()
            guard let dest = CGImageDestinationCreateWithData(data as CFMutableData,UTType.png.identifier as CFString,1,nil) else {
                throw DecodeError.corrupt("Unable to encode image.")
            }
            CGImageDestinationAddImage(dest,image,nil)
            guard CGImageDestinationFinalize(dest) else { throw DecodeError.corrupt("Unable to encode image.") }
            return data as Data
        case .pdf:
            let data = NSMutableData()
            guard let consumer = CGDataConsumer(data:data as CFMutableData) else { throw DecodeError.corrupt("Unable to create report.") }
            var page = CGRect(x:0,y:0,width:612,height:792)
            guard let cg = CGContext(consumer:consumer,mediaBox:&page,nil) else { throw DecodeError.corrupt("Unable to create report.") }
            cg.beginPDFPage(nil)
            cg.setFillColor(CGColor(gray:0.08,alpha:1)); cg.fill(page)
            func line(_ text: String, y: CGFloat, size: CGFloat) {
                let attributes: [NSAttributedString.Key: Any] = [
                    NSAttributedString.Key(kCTFontAttributeName as String):CTFontCreateWithName("Helvetica" as CFString,size,nil),
                    NSAttributedString.Key(kCTForegroundColorAttributeName as String):CGColor(gray:1,alpha:1)
                ]
                cg.textPosition = CGPoint(x:28,y:y)
                CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string:text,attributes:attributes)),cg)
            }
            line(design.name,y:748,size:22)
            Renderer.draw(design,in:cg,rect:CGRect(x:24,y:220,width:564,height:510))
            line("\(design.format.rawValue.uppercased()) · \(design.bounds.width) × \(design.bounds.height) mm",y:180,size:14)
            line("\(design.needleCount) stitches · \(design.jumps) jumps · \(design.colorChanges) color changes",y:155,size:14)
            line("Colors are approximate previews.",y:130,size:11)
            for (i,w) in design.warnings.prefix(5).enumerated() { line(w,y:105-CGFloat(i)*15,size:10) }
            cg.endPDFPage(); cg.closePDF()
            return data as Data
        case .csv:
            var counts = [0]
            for stitch in design.stitches {
                if stitch.operation == .colorChange { counts.append(0) }
                if stitch.operation == .stitch { counts[counts.count-1] += 1 }
            }
            var csv = "block,needle_stitches,palette_index\n"
            for (i,n) in counts.enumerated() {
                csv += "\(i+1),\(n),\(design.paletteIndices.indices.contains(i) ? String(design.paletteIndices[i]) : "")\n"
            }
            return Data(csv.utf8)
        case .json:
            return try JSONSerialization.data(withJSONObject:[
                "name":design.name,"format":design.format.rawValue,"widthMM":design.bounds.width,
                "heightMM":design.bounds.height,"stitches":design.needleCount,"jumps":design.jumps,
                "colorChanges":design.colorChanges,"paletteIndices":design.paletteIndices,"warnings":design.warnings
            ],options:[.prettyPrinted,.sortedKeys])
        }
    }
}
