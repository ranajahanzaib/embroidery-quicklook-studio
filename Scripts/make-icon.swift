import AppKit
import CoreGraphics
let size = 1024
let ctx = CGContext(data:nil,width:size,height:size,bitsPerComponent:8,bytesPerRow:size*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
func color(_ r:CGFloat,_ g:CGFloat,_ b:CGFloat) -> CGColor { CGColor(red:r,green:g,blue:b,alpha:1) }
ctx.setFillColor(color(0.07,0.09,0.11))
ctx.fill(rounded: CGRect(x:32,y:32,width:960,height:960), corner:210)
func hoop(_ inset:CGFloat,_ c:CGColor,_ width:CGFloat) {
    ctx.setStrokeColor(c); ctx.setLineWidth(width)
    ctx.strokeEllipse(in:CGRect(x:inset,y:inset-14,width:1024-2*inset,height:1024-2*inset))
}
hoop(177,color(0.49,0.83,0.75),35)
hoop(213,color(0.30,0.56,0.51),8)
ctx.setFillColor(color(0.49,0.83,0.75))
ctx.fill(CGRect(x:468,y:844,width:88,height:47))
ctx.setLineCap(.round)
for i in 0..<9 {
    let y = CGFloat(340+i*39)
    ctx.setStrokeColor(color(0.49,0.83,0.75))
    ctx.setLineWidth(15)
    ctx.move(to:CGPoint(x:340,y:y))
    ctx.addCurve(to:CGPoint(x:684,y:y+18),control1:CGPoint(x:460,y:y+65),control2:CGPoint(x:570,y:y-48))
    ctx.strokePath()
}
let image = ctx.makeImage()!
let png = NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:])!
try png.write(to:URL(fileURLWithPath:CommandLine.arguments[1]))
extension CGContext {
    func fill(rounded r:CGRect,corner:CGFloat) {
        addPath(CGPath(roundedRect:r,cornerWidth:corner,cornerHeight:corner,transform:nil)); fillPath()
    }
}
