import CoreText
import HoopCatalog
import CoreGraphics
import Foundation
import EmbroideryCore

public enum RenderMode: String, CaseIterable, Sendable { case thread, technical, blocks }
public enum Renderer {
    /// SwiftUI Canvas uses a top-left origin. Convert it to the renderer's Quartz coordinates.
    public static func drawInCanvas(_ design: Design, in cg: CGContext, size: CGSize) {
        cg.saveGState()
        cg.translateBy(x:0,y:size.height)
        cg.scaleBy(x:1,y:-1)
        draw(design,in:cg,rect:CGRect(origin:.zero,size:size))
        cg.restoreGState()
    }
    /// Reserve space for the hoop and design while keeping both centered.
    public static func fitRect(_ design: Design, hoop: Hoop, in rect: CGRect) -> CGRect {
        let b = design.bounds
        guard b.width > 0, b.height > 0, hoop.width > 0, hoop.height > 0,
              hoop.width.isFinite, hoop.height.isFinite else { return rect }
        let designScale = min(rect.width / b.width, rect.height / b.height)
        let combinedScale = min(rect.width / max(b.width,hoop.width), rect.height / max(b.height,hoop.height))
        guard designScale > 0 else { return rect }
        let ratio = min(1,combinedScale / designScale)
        return CGRect(x:rect.midX - rect.width*ratio/2,y:rect.midY - rect.height*ratio/2,
                      width:rect.width*ratio,height:rect.height*ratio)
    }
    public static func hoop(_ hoop: Hoop, around design: Design, in context: CGContext, rect: CGRect) {
        let b = design.bounds
        guard b.width > 0, b.height > 0, hoop.width > 0, hoop.height > 0,
              hoop.width.isFinite, hoop.height.isFinite else { return }
        let scale = min(rect.width / Double(max(1,b.maxX-b.minX)), rect.height / Double(max(1,b.maxY-b.minY))) * 0.9 * 10
        let w = hoop.width * scale, h = hoop.height * scale
        context.saveGState()
        context.setStrokeColor(CGColor(red:0.49,green:0.83,blue:0.75,alpha:0.75))
        context.setLineWidth(1.5)
        context.setLineDash(phase:0,lengths:[6,4])
        let outline = CGRect(x:rect.midX-w/2,y:rect.midY-h/2,width:w,height:h)
        if hoop.shape == .circle { context.strokeEllipse(in:outline) } else { context.stroke(outline) }
        let uw = max(0,hoop.usableWidth - 2 * hoop.margin) * scale
        let uh = max(0,hoop.usableHeight - 2 * hoop.margin) * scale
        if uw.isFinite && uh.isFinite && uw > 0 && uh > 0 && (uw != w || uh != h) {
            context.setLineDash(phase:0,lengths:[2,4])
            let usable = CGRect(x:rect.midX-uw/2,y:rect.midY-uh/2,width:uw,height:uh)
            if hoop.shape == .circle { context.strokeEllipse(in:usable) } else { context.stroke(usable) }
        }
        context.restoreGState()
    }
    public static func draw(_ design: Design, in context: CGContext, rect: CGRect, mode: RenderMode = .thread, jumps: Bool = false, fraction: Double = 1, hiddenBlocks: Set<Int> = [], previewColors: [Int:UInt32] = [:]) {
        let b = design.bounds
        let w = Double(max(1, b.maxX - b.minX)), h = Double(max(1, b.maxY - b.minY))
        let scale = min(rect.width / w, rect.height / h) * 0.9
        let ox = rect.midX - Double(b.minX + b.maxX) * scale / 2
        let oy = rect.midY + Double(b.minY + b.maxY) * scale / 2
        func point(_ x: Int, _ y: Int) -> CGPoint { CGPoint(x: ox + Double(x)*scale, y: oy - Double(y)*scale) }
        let colors: [[CGFloat]] = [[0.49,0.83,0.75],[0.94,0.59,0.36],[0.55,0.66,0.94],[0.88,0.53,0.72],[0.87,0.79,0.49]]
        context.saveGState()
        context.clip(to: rect)
        context.setLineCap(.round)
        var previous = point(0,0), block = 0
        let limit = Int(Double(design.stitches.count) * max(0,min(1,fraction)))
        var path = CGMutablePath()
        func flush() {
            if hiddenBlocks.contains(block) { path = CGMutablePath(); return }
            let c: [CGFloat]
            if let rgb = previewColors[block] {
                c = [CGFloat((rgb >> 16) & 255)/255, CGFloat((rgb >> 8) & 255)/255, CGFloat(rgb & 255)/255]
            } else if design.embeddedThreads.indices.contains(block) {
                let rgb = design.embeddedThreads[block].rgb
                c = [CGFloat((rgb >> 16) & 255)/255, CGFloat((rgb >> 8) & 255)/255, CGFloat(rgb & 255)/255]
            } else if design.paletteIndices.indices.contains(block),
               let t = FormatPalette.color(index: design.paletteIndices[block], format: design.format) {
                c = [CGFloat((t.rgb >> 16) & 255)/255, CGFloat((t.rgb >> 8) & 255)/255, CGFloat(t.rgb & 255)/255]
            } else { c = colors[block % colors.count] }
            context.addPath(path)
            if mode == .technical {
                context.setStrokeColor(CGColor(gray:0.85,alpha:1))
            } else {
                context.setStrokeColor(CGColor(red:c[0],green:c[1],blue:c[2],alpha:1))
            }
            context.setLineWidth(mode == .thread ? max(0.65, scale * 2.5) : mode == .blocks ? max(1.5,scale * 4) : 0.7)
            context.strokePath()
            if mode == .thread {
                context.addPath(path)
                context.setStrokeColor(CGColor(gray:1,alpha:0.18))
                context.setLineWidth(max(0.25,scale * 0.65))
                context.strokePath()
            }
            path = CGMutablePath()
        }
        for s in design.stitches.prefix(limit) {
            let next = point(s.x,s.y)
            switch s.operation {
            case .stitch: path.move(to: previous); path.addLine(to: next)
            case .colorChange: flush(); block += 1
            case .jump:
                if jumps {
                    flush()
                    context.saveGState()
                    context.setLineDash(phase:0,lengths:[3,3])
                    context.move(to:previous); context.addLine(to:next)
                    context.setStrokeColor(CGColor(gray:0.6,alpha:0.7)); context.strokePath()
                    context.restoreGState()
                }
            default: break
            }
            if s.operation == .stitch || s.operation == .jump { previous = next }
        }
        flush()
        context.restoreGState()
    }
}

public extension Renderer {
    /// Rulers use the same millimeter-to-pixel transform as the stitch drawing.
    static func rulers(_ design: Design, in cg: CGContext, rect: CGRect, inches: Bool) {
        let b = design.bounds
        let scale = min(rect.width / Double(max(1,b.maxX-b.minX)),rect.height / Double(max(1,b.maxY-b.minY))) * 0.9
        guard scale.isFinite, scale > 0 else { return }
        let ox = rect.midX - Double(b.minX+b.maxX)*scale/2
        let oy = rect.midY + Double(b.minY+b.maxY)*scale/2
        let step = inches ? 127.0 : 100.0
        // Increase the interval for very large designs to keep the labels legible.
        let interval = step * max(1,ceil(45 / (step*scale)))
        cg.saveGState()
        cg.setStrokeColor(CGColor(gray:0.55,alpha:0.8)); cg.setLineWidth(1)
        let xStart = max(Double(b.minX), (rect.minX-ox)/scale)
        let xEnd = min(Double(b.maxX), (rect.maxX-ox)/scale)
        let yStart = max(Double(b.minY), (oy-rect.maxY)/scale)
        let yEnd = min(Double(b.maxY), (oy-rect.minY)/scale)
        func label(_ n: Double, _ x: Double, _ y: Double) {
            let value = n == 0 ? 0 : n / (inches ? 254 : 10)
            let string = value.formatted(.number.precision(.fractionLength(0...2)))
            let attrs: [NSAttributedString.Key:Any] = [
                NSAttributedString.Key(kCTFontAttributeName as String):CTFontCreateWithName("Helvetica" as CFString,10,nil),
                NSAttributedString.Key(kCTForegroundColorAttributeName as String):CGColor(gray:0.7,alpha:1)
            ]
            cg.textPosition = CGPoint(x:x,y:y)
            CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string:string,attributes:attrs)),cg)
        }
        var x = ceil(xStart/interval)*interval
        while x <= xEnd {
            let px = ox+x*scale
            cg.move(to:CGPoint(x:px,y:rect.minY+16)); cg.addLine(to:CGPoint(x:px,y:rect.minY+21))
            label(x,px+2,rect.minY+5); x += interval
        }
        var y = ceil(yStart/interval)*interval
        while y <= yEnd {
            let py = oy-y*scale
            cg.move(to:CGPoint(x:rect.minX+16,y:py)); cg.addLine(to:CGPoint(x:rect.minX+21,y:py))
            label(y,rect.minX+23,py+2); y += interval
        }
        cg.strokePath()
        cg.restoreGState()
    }
}
