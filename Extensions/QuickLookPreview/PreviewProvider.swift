import AppKit
import QuickLookUI
import UniformTypeIdentifiers
import EmbroideryCore
import EmbroideryRendering

final class PreviewProvider: QLPreviewProvider, QLPreviewingController {
    func providePreview(for request: QLFilePreviewRequest, completionHandler: @escaping (QLPreviewReply?, Error?) -> Void) {
        let url = request.fileURL
        let reply = QLPreviewReply(dataOfContentType: .pdf, contentSize: CGSize(width:720,height:560)) { _ in
            let design: Design?
            let diagnostic: String?
            do {
                design = try DesignFile.read(url)
                diagnostic = nil
            } catch { design = nil; diagnostic = error.localizedDescription }
            let buffer = NSMutableData()
            guard let consumer = CGDataConsumer(data:buffer as CFMutableData) else { throw DecodeError.corrupt("PDF unavailable.") }
            var box = CGRect(x:0,y:0,width:720,height:560)
            guard let cg = CGContext(consumer:consumer,mediaBox:&box,nil) else { throw DecodeError.corrupt("PDF unavailable.") }
            cg.beginPDFPage(nil)
            cg.setFillColor(CGColor(gray:0.075,alpha:1)); cg.fill(box)
            func text(_ string: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat) {
                let line = NSAttributedString(string:string,attributes:[.font:NSFont.systemFont(ofSize:size),.foregroundColor:NSColor.white])
                let ns = NSGraphicsContext(cgContext:cg,flipped:false)
                NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = ns
                line.draw(at:CGPoint(x:x,y:y)); NSGraphicsContext.restoreGraphicsState()
            }
            text(url.lastPathComponent,24,520,20)
            if let d = design {
                Renderer.draw(d,in:cg,rect:CGRect(x:20,y:86,width:680,height:422))
                text("\(d.format.rawValue.uppercased())   •   \(d.bounds.width.formatted()) × \(d.bounds.height.formatted()) mm   •   \(d.needleCount.formatted()) stitches",24,48,14)
                text("Preview colors may differ from original threads. " + (d.warnings.first ?? ""),24,22,11)
            } else { text(diagnostic ?? "Unable to read design.",24,450,15) }
            cg.endPDFPage(); cg.closePDF()
            return buffer as Data
        }
        completionHandler(reply,nil)
    }
}
