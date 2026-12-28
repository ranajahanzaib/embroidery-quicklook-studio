import QuickLookThumbnailing
import EmbroideryCore
import EmbroideryRendering

final class ThumbnailProvider: QLThumbnailProvider {
    override func provideThumbnail(for request: QLFileThumbnailRequest, _ handler: @escaping (QLThumbnailReply?, Error?) -> Void) {
        do {
            let url = request.fileURL
            let d = try DesignFile.read(url)
            handler(QLThumbnailReply(contextSize:request.maximumSize,drawing: { ctx in
                let rect = CGRect(origin:.zero,size:request.maximumSize)
                ctx.setFillColor(CGColor(gray:0.10,alpha:1)); ctx.fill(rect)
                Renderer.draw(d,in:ctx,rect:rect)
                return true
            }),nil)
        } catch { handler(nil,error) }
    }
}
