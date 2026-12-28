import SwiftUI
import AppKit
import HoopDesignSystem
import EmbroideryCore
import EmbroideryRendering

struct LibraryEntry: Identifiable {
    var id: URL { url }
    let url: URL
    let design: Design
    let date: Date
}
struct LibraryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var entries: [LibraryEntry] = []
    @State private var search = ""
    @State private var format = "All"
    @State private var sort = "Name"
    @State private var grid = true
    @State private var loading = false
    @State private var selected: Set<URL> = []
    @State private var compare = false
    @State private var task: Task<Void,Never>?
    var open: (URL) -> Void
    var visible: [LibraryEntry] {
        entries.filter { (search.isEmpty || $0.url.lastPathComponent.localizedCaseInsensitiveContains(search)) && (format == "All" || $0.design.format.rawValue == format.lowercased()) }.sorted {
            switch sort {
            case "Stitches": $0.design.needleCount > $1.design.needleCount
            case "Size": $0.design.bounds.width * $0.design.bounds.height > $1.design.bounds.width * $1.design.bounds.height
            case "Date": $0.date > $1.date
            default: $0.url.lastPathComponent.localizedStandardCompare($1.url.lastPathComponent) == .orderedAscending
            }
        }
    }
    func choose() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true; panel.canChooseFiles = false
        guard panel.runModal() == .OK, let folder = panel.url else { return }
        task?.cancel(); entries = []; selected = []; loading = true
        task = Task {
            let scoped = folder.startAccessingSecurityScopedResource()
            defer { if scoped { folder.stopAccessingSecurityScopedResource() }; loading = false }
            let files = (try? FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:[.fileSizeKey,.contentModificationDateKey],options:[.skipsHiddenFiles])) ?? []
            for url in files where Format(rawValue:url.pathExtension.lowercased()) != nil {
                if Task.isCancelled { break }
                let entry = await Task.detached { () -> LibraryEntry? in
                    guard let values = try? url.resourceValues(forKeys:[.fileSizeKey,.contentModificationDateKey]),
                          (values.fileSize ?? 0) <= 64*1024*1024,
                          let data = try? Data(contentsOf:url),
                          let design = try? Decoder.decode(data,filename:url.lastPathComponent) else { return nil }
                    return LibraryEntry(url:url,design:design,date:values.contentModificationDate ?? .distantPast)
                }.value
                if let entry { entries.append(entry) }
            }
        }
    }
    var body: some View {
        VStack {
            HStack(spacing:12) {
                Button("Choose folder…",action:choose).buttonStyle(HoopActionStyle())
                TextField("Search designs",text:$search).textFieldStyle(.roundedBorder)
                Picker("Format",selection:$format) { ForEach(["All","DST","PES","JEF"],id:\.self) { Text($0) } }.frame(width:110)
                Picker("Sort",selection:$sort) { ForEach(["Name","Size","Stitches","Date"],id:\.self) { Text($0) } }.frame(width:130)
                Toggle("Grid",isOn:$grid)
            }.padding(.horizontal,20).padding(.vertical,14)
            if loading { ProgressView("Reading designs…").padding() }
            ScrollView {
                LazyVGrid(columns:[GridItem(.adaptive(minimum:grid ? 170 : 600))],spacing:12) {
                    ForEach(visible) { entry in
                        VStack(alignment:.leading) {
                            Canvas { ctx,size in
                                ctx.withCGContext { cg in Renderer.drawInCanvas(entry.design,in:cg,size:size) }
                            }.frame(height:grid ? 120 : 70).background(.black.opacity(0.8))
                            Toggle(entry.url.lastPathComponent,isOn:Binding(get:{selected.contains(entry.url)},set:{ value in
                                if value { selected.insert(entry.url) } else { selected.remove(entry.url) }
                            }))
                            Text("\(entry.design.bounds.width.formatted()) × \(entry.design.bounds.height.formatted()) mm").font(.caption)
                        }.padding(12).background(.quaternary,in:RoundedRectangle(cornerRadius:12))
                        .contentShape(RoundedRectangle(cornerRadius:12))
                        .onTapGesture(count:2) { open(entry.url); dismiss() }
                    }
                }.padding()
            }
            HStack(spacing:12) {
                Button("Compare selected") { compare = true }.buttonStyle(HoopActionStyle(.primary)).disabled(selected.count < 2)
                Spacer()
                Button("Close") { dismiss() }.buttonStyle(HoopActionStyle())
            }.padding(.horizontal,20).padding(.vertical,14)
        }
        .frame(minWidth:720,minHeight:440)
        .onDisappear { task?.cancel() }
        .sheet(isPresented:$compare) {
            VStack {
                ScrollView(.horizontal) {
                    HStack(alignment:.top) {
                        ForEach(entries.filter { selected.contains($0.url) }) { e in
                            VStack(alignment:.leading) {
                                Text(e.url.lastPathComponent).font(.headline)
                                Canvas { ctx,size in
                                    ctx.withCGContext { Renderer.drawInCanvas(e.design,in:$0,size:size) }
                                }.frame(width:220,height:180).background(.black.opacity(0.8))
                                Text("Format · \(e.design.format.rawValue.uppercased())")
                                Text("Size · \(e.design.bounds.width.formatted()) × \(e.design.bounds.height.formatted()) mm")
                                Text("Stitches · \(e.design.needleCount)")
                                Text("Color changes · \(e.design.colorChanges)")
                            }.padding()
                        }
                    }
                }
                Button("Done") { compare = false }.buttonStyle(HoopActionStyle(.primary))
            }.padding()
        }
    }
}
