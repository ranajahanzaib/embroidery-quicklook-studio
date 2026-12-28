import HoopDesignSystem
import HoopCatalog
import UIKit
import SwiftUI
import UniformTypeIdentifiers
import EmbroideryCore
import EmbroideryRendering

struct PadDocument: Codable, Identifiable {
    var id: String
    var bookmark: Data
    var favorite: Bool
    func resolve() -> URL? {
        var stale = false
        return try? URL(resolvingBookmarkData:bookmark,options:[],relativeTo:nil,bookmarkDataIsStale:&stale)
    }
}

@MainActor @Observable final class PadState {
    var documents: [PadDocument] = {
        let data = UserDefaults.standard.data(forKey:"padLibraryV1") ?? Data()
        return (try? JSONDecoder().decode([PadDocument].self,from:data)) ?? []
    }()
    var currentURL: URL?
    var shareURL: URL?
    var comparison: [Design] = []
    var folderFiles: [URL] = []
    var folderURL: URL?
    var showFolder = false
    var showComparison = false
    func browse(_ url: URL) {
        if let old = folderURL { old.stopAccessingSecurityScopedResource() }
        _ = url.startAccessingSecurityScopedResource()
        folderURL = url
        do {
            folderFiles = try FileManager.default.contentsOfDirectory(at:url,includingPropertiesForKeys:nil,options:[.skipsHiddenFiles])
                .filter { Format(rawValue:$0.pathExtension.lowercased()) != nil }
                .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
            showFolder = true
        } catch { self.error = error.localizedDescription }
    }
    func compare(_ urls: [URL]) async {
        var result: [Design] = []
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            if let d = try? await DesignFile.readAsync(url) { result.append(d) }
        }
        comparison = result
        if result.count >= 2 { showComparison = true }
        else { error = "Select at least two readable embroidery designs." }
    }
    func saveLibrary() {
        if let data = try? JSONEncoder().encode(documents) { UserDefaults.standard.set(data,forKey:"padLibraryV1") }
    }
    func remember(_ url: URL, favorite: Bool? = nil) {
        guard let bookmark = try? url.bookmarkData(options:.minimalBookmark,includingResourceValuesForKeys:nil,relativeTo:nil) else { return }
        let id = url.absoluteString
        let old = documents.first { $0.id == id }
        documents.removeAll { $0.id == id }
        documents.insert(PadDocument(id:id,bookmark:bookmark,favorite:favorite ?? old?.favorite ?? false),at:0)
        if documents.count > 100 { documents.removeLast() }
        saveLibrary()
    }
    func export(_ kind: DesignExport.Kind) {
        guard let design else { return }
        do {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString,isDirectory:true)
            try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
            let url = directory.appendingPathComponent(design.name).appendingPathExtension(kind.rawValue)
            try DesignExport.data(design,kind:kind).write(to:url,options:.atomic)
            shareURL = url
        } catch { self.error = error.localizedDescription }
    }
    var design: Design?
    var error: String?
    var mode: RenderMode = .thread
    var zoom = 1.0
    var offset = CGSize.zero
    var progress = 1.0
    var playing = false
    func open(_ url: URL) async {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            design = try await DesignFile.readAsync(url)
            currentURL = url
            remember(url)
            zoom = 1; offset = .zero; progress = 1; error = nil; playing = false
        } catch { self.error = error.localizedDescription }
    }
}
@main struct HoopPreviewPad: App {
    @State private var state = PadState()
    @State private var importing = false
    @State private var importingFolder = false
    @State private var importingComparison = false
    @AppStorage("hoopWidth") private var hoopWidth = 130.0
    @AppStorage("hoopHeight") private var hoopHeight = 180.0
    @AppStorage("showHoop") private var showHoop = true
    @AppStorage("appearance") private var appearance = "dark"
    private var sidebar: some View {
                List {
                    Section("Workspace") {
                        Button { importing = true } label: {
                            Label("Open design…",systemImage:"doc").frame(maxWidth:.infinity,minHeight:44,alignment:.leading).contentShape(Rectangle())
                        }
                        Button { importingFolder = true } label: {
                            Label("Browse folder…",systemImage:"folder").frame(maxWidth:.infinity,minHeight:44,alignment:.leading).contentShape(Rectangle())
                        }
                        Button { importingComparison = true } label: {
                            Label("Compare designs…",systemImage:"rectangle.split.2x1").frame(maxWidth:.infinity,minHeight:44,alignment:.leading).contentShape(Rectangle())
                        }
                    }
                    Section("Favorites") {
                        ForEach(state.documents.filter(\.favorite)) { item in
                            Button {
                                if let url = item.resolve() { Task { await state.open(url) } }
                            } label: {
                                Text(URL(string:item.id)?.lastPathComponent ?? item.id)
                                    .frame(maxWidth:.infinity,minHeight:44,alignment:.leading).contentShape(Rectangle())
                            }
                        }
                    }
                    Section("Recent designs") {
                        ForEach(state.documents) { item in
                            Button {
                                if let url = item.resolve() { Task { await state.open(url) } }
                            } label: {
                                Text(URL(string:item.id)?.lastPathComponent ?? item.id)
                                    .frame(maxWidth:.infinity,minHeight:44,alignment:.leading).contentShape(Rectangle())
                            }
                        }
                    }
                    if let d = state.design {
                        Section("Design") {
                            Text(d.name)
                            LabeledContent("Format",value:d.format.rawValue.uppercased())
                            LabeledContent("Width",value:"\(d.bounds.width.formatted()) mm")
                            LabeledContent("Height",value:"\(d.bounds.height.formatted()) mm")
                            LabeledContent("Stitches",value:d.needleCount.formatted())
                            LabeledContent("Jumps",value:d.jumps.formatted())
                        }
                        Section("Hoop fit") {
                            let hoop = Hoop(width:hoopWidth,height:hoopHeight)
                            Label(hoop.fit(d.bounds).rawValue,systemImage:"circle.dashed")
                            Toggle("Show hoop",isOn:$showHoop)
                            TextField("Usable width (mm)",value:$hoopWidth,format:.number)
                            TextField("Usable height (mm)",value:$hoopHeight,format:.number)
                                .keyboardType(.decimalPad)
                        }
                        Section("Thread blocks") {
                            ForEach(Array(d.paletteIndices.enumerated()),id:\.offset) { i, index in
                                Text("\(i+1). \(FormatPalette.color(index:index,format:d.format)?.name ?? "Unspecified")")
                            }
                        }
                    }
                    Picker("Appearance",selection:$appearance) {
                        ForEach(["dark","light","system"],id:\.self) { Text($0.capitalized).tag($0) }
                    }
                }.buttonStyle(.plain).environment(\.defaultMinListRowHeight,44).navigationTitle("Hoop Preview")
    }
    var body: some Scene {
        WindowGroup {
            NavigationSplitView {
                sidebar
            } detail: {
                VStack {
                    if let d = state.design {
                        Canvas { ctx,size in
                            ctx.withCGContext { cg in
                                cg.saveGState()
                                cg.translateBy(x:size.width/2 + state.offset.width,y:size.height/2 + state.offset.height)
                                cg.scaleBy(x:state.zoom,y:state.zoom)
                                cg.translateBy(x:-size.width/2,y:-size.height/2)
                                cg.translateBy(x:0,y:size.height)
                                cg.scaleBy(x:1,y:-1)
                                let rect = CGRect(origin:.zero,size:size)
                                let hoop = Hoop(width:hoopWidth,height:hoopHeight)
                                let fitted = showHoop ? Renderer.fitRect(d,hoop:hoop,in:rect) : rect
                                Renderer.draw(d,in:cg,rect:fitted,mode:state.mode,fraction:state.progress)
                                if showHoop { Renderer.hoop(hoop,around:d,in:cg,rect:fitted) }
                                cg.restoreGState()
                            }
                        }
                        .background(HoopStyle.canvas)
                        .gesture(MagnifyGesture().onChanged { state.zoom = min(5,max(1,$0.magnification)) })
                        .simultaneousGesture(DragGesture().onChanged { state.offset = $0.translation })
                        HStack {
                            Button { state.progress = 0; state.playing = false } label: { Image(systemName:"backward.end.fill") }
                                .buttonStyle(HoopActionStyle(.quiet)).accessibilityLabel("Restart")
                            Button {
                                if state.progress >= 1 { state.progress = 0 }
                                state.playing.toggle()
                            } label: { Image(systemName:state.playing ? "pause.fill":"play.fill") }
                                .buttonStyle(HoopActionStyle(.primary)).accessibilityLabel(state.playing ? "Pause" : "Play")
                            Slider(value:$state.progress,in:0...1)
                            Button("Fit") { state.zoom = 1; state.offset = .zero }.buttonStyle(HoopActionStyle())
                        }.padding(.horizontal,20).padding(.vertical,12)
                    } else {
                        ContentUnavailableView("Inspect a design",systemImage:"circle.hexagongrid",description:Text("Open an embroidery file from Files."))
                    }
                }
                .navigationTitle(state.design?.name ?? "Design canvas")
                .toolbar {
                    Button("Open",systemImage:"folder") { importing = true }
                    if let url = state.currentURL {
                        Button("Favorite",systemImage:"star") {
                            let favorite = state.documents.first { $0.id == url.absoluteString }?.favorite ?? false
                            state.remember(url,favorite:!favorite)
                        }
                    }
                    if let d = state.design {
                        Menu {
                            ForEach(DesignExport.Kind.allCases,id:\.self) { kind in
                                Button(kind.rawValue.uppercased()) { state.export(kind) }
                            }
                        } label: { Label("Export",systemImage:"square.and.arrow.up") }
                        ShareLink(item:"\(d.name) · \(d.format.rawValue.uppercased()) · \(d.bounds.width) × \(d.bounds.height) mm · \(d.needleCount) stitches") {
                            Label("Share summary",systemImage:"square.and.arrow.up")
                        }
                    }
                    Picker("Rendering",selection:$state.mode) {
                        ForEach(RenderMode.allCases,id:\.self) { Text($0.rawValue.capitalized).tag($0) }
                    }
                }
            }
            .sheet(isPresented:$state.showFolder) {
                NavigationStack {
                    List(state.folderFiles,id:\.self) { url in
                        Button {
                            state.showFolder = false
                            Task { await state.open(url) }
                        } label: {
                            Text(url.lastPathComponent).frame(maxWidth:.infinity,minHeight:44,alignment:.leading)
                                .contentShape(Rectangle())
                        }
                    }.navigationTitle(state.folderURL?.lastPathComponent ?? "Folder")
                    .toolbar { Button("Done") { state.showFolder = false } }
                }
            }
            .sheet(isPresented:$state.showComparison) {
                NavigationStack {
                    ScrollView(.horizontal) {
                        HStack(alignment:.top,spacing:16) {
                            ForEach(Array(state.comparison.enumerated()),id:\.offset) { _, design in
                                VStack(alignment:.leading,spacing:10) {
                                    Text(design.name).font(.headline)
                                    Canvas { ctx,size in
                                        ctx.withCGContext { Renderer.drawInCanvas(design,in:$0,size:size) }
                                    }.frame(width:220,height:200).background(HoopStyle.canvas)
                                    Text(design.format.rawValue.uppercased())
                                    Text("\(design.bounds.width.formatted()) × \(design.bounds.height.formatted()) mm")
                                    Text("\(design.needleCount.formatted()) stitches")
                                    Text("\(design.colorChanges + 1) color blocks")
                                    Text(Hoop(width:hoopWidth,height:hoopHeight).fit(design.bounds).rawValue)
                                }.padding()
                            }
                        }
                    }.navigationTitle("Compare designs")
                    .toolbar { Button("Done") { state.showComparison = false } }
                }
            }
            .fileImporter(isPresented:$importingFolder,allowedContentTypes:[.folder]) { result in
                if case .success(let url) = result { state.browse(url) }
            }
            .fileImporter(isPresented:$importingComparison,allowedContentTypes:[.data],allowsMultipleSelection:true) { result in
                if case .success(let urls) = result { Task { await state.compare(urls) } }
            }
            .sheet(isPresented:Binding(get:{state.shareURL != nil},set:{ if !$0 { state.shareURL = nil } })) {
                if let url = state.shareURL { ActivityShare(url:url) }
            }
            .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
            .fileImporter(isPresented:$importing,allowedContentTypes:[.data]) { result in
                if case .success(let u) = result { Task { await state.open(u) } }
            }
            .onOpenURL { u in Task { await state.open(u) } }
            .alert("Unable to open design",isPresented:Binding(get:{state.error != nil},set:{if !$0 { state.error = nil }})) {
                Button("OK") { state.error = nil }
            } message: { Text(state.error ?? "") }
            .task(id:state.playing) {
                while state.playing && !Task.isCancelled {
                    try? await Task.sleep(for:.milliseconds(40))
                    state.progress = min(1,state.progress + 0.005)
                    if state.progress >= 1 { state.playing = false }
                }
            }
        }
    }
}

struct ActivityShare: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems:[url],applicationActivities:nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
