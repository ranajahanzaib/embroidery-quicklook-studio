import SwiftUI
import EmbroideryCore
import EmbroideryRendering
import HoopCatalog
import HoopDesignSystem

struct DesignTile: View {
    let url: URL
    var action: () -> Void
    @State private var design: Design?
    var body: some View {
        Button(action:action) {
            VStack(alignment:.leading,spacing:8) {
                ZStack {
                    HoopStyle.canvas
                    if let design {
                        Canvas { ctx,size in
                            ctx.withCGContext { Renderer.drawInCanvas(design,in:$0,size:size) }
                        }
                    } else {
                        Image(systemName:"doc").foregroundStyle(.secondary)
                    }
                }.frame(height:125).clipShape(RoundedRectangle(cornerRadius:8))
                Text(url.deletingPathExtension().lastPathComponent).font(.headline).lineLimit(1)
                if let design {
                    Text("\(design.format.rawValue.uppercased()) · \(design.bounds.width.formatted()) × \(design.bounds.height.formatted()) mm")
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            .frame(maxWidth:.infinity,alignment:.leading)
        }.buttonStyle(HoopTileStyle())
        .task(id:url) {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            design = try? await DesignFile.readAsync(url)
        }
    }
}

struct DesignLibraryPage: View {
    let title: String
    let urls: [URL]
    let hoop: Hoop
    let open: (URL) -> Void
    let browse: () -> Void
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:20) {
                HStack {
                    Text(title).font(.title2.weight(.semibold))
                    Spacer()
                    Button("Open folder…",systemImage:"folder") { browse() }
                        .buttonStyle(HoopActionStyle())
                }
                if title == "Overview" {
                    HStack(spacing:16) {
                        Label("DST",systemImage:"doc")
                        Label("PES",systemImage:"doc")
                        Label("JEF",systemImage:"doc")
                        Spacer()
                        Label("\(hoop.usableWidth.formatted()) × \(hoop.usableHeight.formatted()) mm",systemImage:"circle.dashed")
                    }.font(.subheadline).foregroundStyle(.secondary)
                    Text("Recently inspected").font(.headline)
                }
                if urls.isEmpty {
                    ContentUnavailableView("No designs yet",systemImage:"square.grid.2x2",
                        description:Text("Open a design or choose a folder to start inspecting files."))
                        .frame(maxWidth:.infinity,minHeight:240)
                } else {
                    LazyVGrid(columns:[GridItem(.adaptive(minimum:180),spacing:12)],spacing:12) {
                        ForEach(urls,id:\.self) { url in DesignTile(url:url) { open(url) } }
                    }
                }
            }.padding(24)
        }
    }
}
