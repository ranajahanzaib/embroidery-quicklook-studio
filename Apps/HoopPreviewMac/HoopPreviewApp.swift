import HoopDesignSystem
import HoopCatalog
import CoreSpotlight
import SwiftUI
import UniformTypeIdentifiers
import EmbroideryCore
import EmbroideryRendering

@MainActor @Observable final class Inspector {
    var design: Design?
    var url: URL?
    var error: String?
    var mode: RenderMode = .thread
    var jumps = false
    var grid = true
    var zoom = 1.0
    var progress = 1.0
    var playing = false
    var hiddenBlocks: Set<Int> = []
    var previewColors: [Int:UInt32] = [:]
    var speed = 1.0
    var saved = LocalLibrary.load()
    var recent: [URL] { saved.compactMap(LocalLibrary.resolve) }
    var favorites: [URL] { saved.filter(\.favorite).compactMap(LocalLibrary.resolve) }
    func remember(_ url: URL, favorite: Bool? = nil) {
        guard let bookmark = try? url.bookmarkData(options:.withSecurityScope,includingResourceValuesForKeys:nil,relativeTo:nil) else { return }
        let old = saved.first { LocalLibrary.resolve($0) == url }
        saved.removeAll { LocalLibrary.resolve($0) == url }
        saved.insert(SavedDesign(bookmark:bookmark,name:url.lastPathComponent,favorite:favorite ?? old?.favorite ?? false),at:0)
        if saved.count > 100 { saved.removeLast() }
        LocalLibrary.save(saved)
    }
    func open(_ url: URL) async {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let d = try await DesignFile.readAsync(url)
            design = d; self.url = url; error = nil; progress = 1; playing = false; hiddenBlocks = []; previewColors = [:]
            remember(url)
            if UserDefaults.standard.object(forKey:"indexEnabled") as? Bool != false { InspectionServices.index(d,url:url) }
        } catch { self.error = error.localizedDescription }
    }
    func pick() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = ["dst","pes","jef"].compactMap { UTType(filenameExtension:$0) }
        if panel.runModal() == .OK, let u = panel.url { Task { await open(u) } }
    }
}
struct Workspace: View {
    @Bindable var state: Inspector
    @AppStorage("appearance") var appearance = "dark"
    @AppStorage("indexEnabled") var indexEnabled = true
    @AppStorage("measurementUnit") var unit = MeasurementUnit.millimeters.rawValue
    @AppStorage("showRulers") var showRulers = true
    var measurement: MeasurementUnit { MeasurementUnit(rawValue:unit) ?? .millimeters }
    @AppStorage("hoopWidth") var hoopWidth = 130.0
    @AppStorage("hoopHeight") var hoopHeight = 180.0
    @AppStorage("usableWidth") var usableWidth = 130.0
    @AppStorage("usableHeight") var usableHeight = 180.0
    @AppStorage("hoopMargin") var hoopMargin = 0.0
    @AppStorage("hoopShape") var hoopShape = HoopShape.rectangle.rawValue
    var selectedHoop: Hoop {
        Hoop(width:hoopWidth,height:hoopHeight,usableWidth:usableWidth,usableHeight:usableHeight,
             margin:hoopMargin,shape:HoopShape(rawValue:hoopShape) ?? .rectangle)
    }
    @State var selection = "Overview"
    @State var showLibrary = false
    @State var showHoop = true
    func previewColor(_ index: Int, fallback: UInt32) -> Binding<Color> {
        Binding(get:{
            let rgb = state.previewColors[index] ?? fallback
            return Color(red:Double((rgb >> 16) & 255)/255,green:Double((rgb >> 8) & 255)/255,blue:Double(rgb & 255)/255)
        },set:{ color in
            guard let c = NSColor(color).usingColorSpace(.deviceRGB) else { return }
            let r = UInt32(max(0,min(255,Int(c.redComponent * 255))))
            let g = UInt32(max(0,min(255,Int(c.greenComponent * 255))))
            let b = UInt32(max(0,min(255,Int(c.blueComponent * 255))))
            state.previewColors[index] = r << 16 | g << 8 | b
        })
    }
    var body: some View {
        NavigationSplitView {
            List(selection:$selection) {
                Section("Workspace") {
                    Label("Overview",systemImage:"square.grid.2x2").tag("Overview")
                    Label("Recent designs",systemImage:"clock").tag("Recent designs")
                    Button { showLibrary = true } label: {
                        Label("Open folder",systemImage:"folder").frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,6).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("openFolder")
                    Button { showLibrary = true } label: {
                        Label("Compare designs",systemImage:"rectangle.split.2x1").frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,6).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                    Label("Hoop collection",systemImage:"circle.dashed").tag("Hoop collection")
                    Label("Favorites",systemImage:"star").tag("Favorites")
                    Label("Settings",systemImage:"gearshape").tag("Settings")
                }
            }.navigationSplitViewColumnWidth(min:180,ideal:210,max:260)
            .safeAreaInset(edge:.bottom) {
                Label("Hoop Preview",systemImage:"circle.hexagongrid").font(.headline).padding()
            }
        } detail: {
            HSplitView {
                VStack(spacing:0) {
                    if selection == "Settings" || selection == "Hoop collection" {
                        Form {
                            Picker("Appearance",selection:$appearance) { ForEach(["dark","light","system"],id:\.self) { Text($0.capitalized).tag($0) } }.accessibilityIdentifier("appearancePicker")
                            Picker("Measurement units",selection:$unit) {
                                ForEach(MeasurementUnit.allCases,id:\.self) { Text($0.rawValue.capitalized).tag($0.rawValue) }
                            }
                            Toggle("Show rulers",isOn:$showRulers)
                            Section("Hoop dimensions") {
                                Menu("Common sizes") {
                                    ForEach(Hoop.common.indices,id:\.self) { i in
                                        let size = Hoop.common[i]
                                        Button("\(Int(size.0)) × \(Int(size.1)) mm") {
                                            hoopWidth = size.0; hoopHeight = size.1
                                            usableWidth = size.0; usableHeight = size.1
                                            hoopShape = HoopShape.rectangle.rawValue
                                        }
                                    }
                                }
                                TextField("Nominal width (mm)",value:$hoopWidth,format:.number)
                                TextField("Nominal height (mm)",value:$hoopHeight,format:.number)
                                TextField("Usable width (mm)",value:$usableWidth,format:.number)
                                TextField("Usable height (mm)",value:$usableHeight,format:.number)
                                TextField("Safety margin per side (mm)",value:$hoopMargin,format:.number)
                                Picker("Shape",selection:$hoopShape) {
                                    ForEach(HoopShape.allCases,id:\.self) { Text($0.rawValue.capitalized).tag($0.rawValue) }
                                }
                                Text("Confirm the usable sewing area in your machine manual.").foregroundStyle(.secondary)
                            }
                            Toggle("Index opened designs in Spotlight",isOn:$indexEnabled)
                                .onChange(of:indexEnabled) { _, enabled in if !enabled { InspectionServices.clearIndex() } }
                            Button("Clear Spotlight index") { InspectionServices.clearIndex() }
                            Button("Clear recent designs") {
                                state.saved.removeAll { !$0.favorite }
                                LocalLibrary.save(state.saved)
                            }
                        }.padding()
                    } else if ["Overview","Recent designs","Favorites"].contains(selection) {
                        DesignLibraryPage(title:selection,urls:selection == "Favorites" ? state.favorites : state.recent,
                            hoop:selectedHoop,open:{ url in
                                Task { await state.open(url); selection = "Design" }
                            },browse:{ showLibrary = true })
                    } else if let d = state.design {
                        HStack {
                            Text(state.url?.lastPathComponent ?? d.name).font(.headline).accessibilityIdentifier("designTitle")
                            Spacer()
                            Picker("Rendering",selection:$state.mode) {
                                ForEach(RenderMode.allCases,id:\.self) { Text($0.rawValue.capitalized).tag($0) }
                            }.labelsHidden().frame(width:140)
                        }.padding()
                        GeometryReader { geo in
                            ScrollView([.horizontal,.vertical]) {
                                Canvas { ctx, size in
                                    let rect = CGRect(origin:.zero,size:size)
                                    if state.grid {
                                        var p = Path()
                                        for x in stride(from:0.0,to:size.width,by:24) { p.move(to:CGPoint(x:x,y:0)); p.addLine(to:CGPoint(x:x,y:size.height)) }
                                        for y in stride(from:0.0,to:size.height,by:24) { p.move(to:CGPoint(x:0,y:y)); p.addLine(to:CGPoint(x:size.width,y:y)) }
                                        ctx.stroke(p,with:.color(.secondary.opacity(0.13)),lineWidth:1)
                                    }
                                    ctx.withCGContext { cg in
                                        cg.saveGState()
                                        cg.translateBy(x:0,y:size.height); cg.scaleBy(x:1,y:-1)
                                        let fitted = showHoop ? Renderer.fitRect(d,hoop:selectedHoop,in:rect) : rect
                                        Renderer.draw(d,in:cg,rect:fitted,mode:state.mode,jumps:state.jumps,fraction:state.progress,hiddenBlocks:state.hiddenBlocks,previewColors:state.previewColors)
                                        if showRulers { Renderer.rulers(d,in:cg,rect:fitted,inches:measurement == .inches) }
                                        if showHoop { Renderer.hoop(selectedHoop,around:d,in:cg,rect:fitted) }
                                        cg.restoreGState()
                                    }
                                }.frame(width:geo.size.width*state.zoom,height:geo.size.height*state.zoom)
                            }
                        }.background(HoopStyle.canvas)
                        HStack(spacing:12) {
                            Button { state.progress = 0; state.playing = false } label: { Image(systemName:"backward.end.fill") }.buttonStyle(HoopActionStyle(.quiet)).accessibilityLabel("Restart")
                            Button {
                                if state.progress >= 1 { state.progress = 0 }
                                state.playing.toggle()
                            } label: { Image(systemName:state.playing ? "pause.fill":"play.fill") }.buttonStyle(HoopActionStyle(.quiet)).accessibilityLabel(state.playing ? "Pause" : "Play")
                            Picker("Speed",selection:$state.speed) {
                                ForEach([0.5,1,2,4],id:\.self) { Text("\($0.formatted())×").tag($0) }
                            }.labelsHidden().frame(width:80)
                            Slider(value:$state.progress,in:0...1)
                            Text("\(Int(state.progress*100))%").monospacedDigit()
                        }.padding(.horizontal,16).padding(.vertical,12)
                    } else {
                        ContentUnavailableView {
                            Label("Inspect a design",systemImage:"circle.hexagongrid")
                        } description: { Text("Open a DST, PES or JEF file to view its stitches.") } actions: {
                            Button("Open design…") { state.pick() }.buttonStyle(HoopActionStyle(.primary))
                        }.frame(maxWidth:.infinity,maxHeight:.infinity)
                    }
                }.frame(minWidth:420,maxWidth:.infinity)
                if let d = state.design {
                    Form {
                        Section("Design") {
                            LabeledContent("Format",value:d.format.rawValue.uppercased())
                            LabeledContent("Width",value:measurement.display(d.bounds.width))
                            LabeledContent("Height",value:measurement.display(d.bounds.height))
                            LabeledContent("Stitches",value:d.needleCount.formatted())
                        }
                        Section("Hoop fit") {
                            let evaluation = selectedHoop.evaluate(d.bounds)
                            let fit = evaluation.status
                            Label(fit.rawValue,systemImage:fit == .no || fit == .unknown ? "xmark.circle" : "checkmark.circle")
                            Text("Usable \(usableWidth.formatted()) × \(usableHeight.formatted()) mm").foregroundStyle(.secondary)
                            if fit != .unknown {
                                LabeledContent("Horizontal clearance",value:"\(evaluation.horizontalClearance.formatted()) mm")
                                LabeledContent("Vertical clearance",value:"\(evaluation.verticalClearance.formatted()) mm")
                                if evaluation.safetyMarginViolated { Label("Safety margin exceeded",systemImage:"exclamationmark.triangle") }
                            }
                        }
                        Section("Thread blocks") {
                            ForEach(0..<min(256,d.colorChanges + 1),id:\.self) { i in
                                let thread = d.embeddedThreads.indices.contains(i) ? d.embeddedThreads[i] : d.paletteIndices.indices.contains(i) ? FormatPalette.color(index:d.paletteIndices[i],format:d.format) : nil
                                HStack {
                                    Toggle("Block \(i+1) visibility",isOn:Binding(get:{ !state.hiddenBlocks.contains(i) },set:{
                                        if $0 { state.hiddenBlocks.remove(i) } else { state.hiddenBlocks.insert(i) }
                                    })).labelsHidden().toggleStyle(.checkbox)
                                    if let thread {
                                        let rgb = thread.rgb
                                        ColorPicker("Preview color for block \(i+1)",selection:previewColor(i, fallback:rgb),supportsOpacity:false).labelsHidden()
                                        VStack(alignment:.leading) {
                                            Text("\(i+1). \(thread.name)")
                                            Text(d.embeddedThreads.indices.contains(i) ? "Embedded thread" : "Format chart").font(.caption).foregroundStyle(.secondary)
                                        }
                                    } else {
                                        ColorPicker("Preview color for block \(i+1)",selection:previewColor(i,fallback:0x7DD3C0),supportsOpacity:false).labelsHidden()
                                        Text("Block \(i+1) · Preview color")
                                    }
                                }
                                if state.previewColors[i] != nil {
                                    Button("Reset preview color") { state.previewColors[i] = nil }
                                        .buttonStyle(HoopActionStyle(.quiet)).font(.caption)
                                }
                                let count = d.blockStitchCounts[i]
                                Text("\(count.formatted()) stitches · \((Double(count) / Double(max(1,d.needleCount))).formatted(.percent.precision(.fractionLength(1))))")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Section("Commands") {
                            LabeledContent("Color changes",value:d.colorChanges.formatted())
                            LabeledContent("Jumps",value:d.jumps.formatted())
                            LabeledContent("Explicit trims",value:d.trims.formatted())
                        }
                        if !d.warnings.isEmpty { Section("Warnings") { ForEach(d.warnings,id:\.self) { Text($0) } } }
                    }.formStyle(.grouped).frame(minWidth:230,idealWidth:260,maxWidth:360)
                }
            }
        }
        .toolbar {
            Button { state.pick() } label: { Label("Open",systemImage:"folder") }
            Button {
                if let url = state.url { state.remember(url,favorite:!state.favorites.contains(url)) }
            } label: { Label("Favorite",systemImage:state.url.map { state.favorites.contains($0) } == true ? "star.fill" : "star") }.disabled(state.url == nil)
            Button { showLibrary = true } label: { Label("Library",systemImage:"square.grid.2x2") }
            Button { state.zoom = 1 } label: { Label("Fit",systemImage:"arrow.up.left.and.arrow.down.right") }
            Button { state.zoom = min(4,state.zoom*1.25) } label: { Label("Zoom in",systemImage:"plus.magnifyingglass") }
            Menu {
                ForEach(Array(["PNG image","PDF report","CSV summary","JSON metadata"].enumerated()),id:\.offset) { index, title in
                    Button(title) {
                        if let d = state.design {
                            do { try InspectionServices.export(d,source:state.url,kind:index) }
                            catch { state.error = error.localizedDescription }
                        }
                    }
                }
            } label: { Label("Export",systemImage:"square.and.arrow.up") }.disabled(state.design == nil)
            Toggle(isOn:$showHoop) { Label("Hoop",systemImage:"circle.dashed").labelStyle(.iconOnly) }.help("Show hoop")
            Toggle(isOn:$state.grid) { Label("Grid",systemImage:"grid").labelStyle(.iconOnly) }.help("Show grid")
            Toggle(isOn:$state.jumps) { Label("Jumps",systemImage:"point.topleft.down.to.point.bottomright.curvepath").labelStyle(.iconOnly) }.help("Show jump stitches")
        }
        .onChange(of:state.url) { _, url in
            if url != nil { selection = "Design" }
        }
        .sheet(isPresented:$showLibrary) {
            LibraryView { url in Task { await state.open(url); selection = "Design" } }
        }
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
        .onDrop(of:[.fileURL],isTargeted:nil) { providers in
            guard let p = providers.first else { return false }
            _ = p.loadObject(ofClass:URL.self) { u,_ in if let u = u as? URL { Task { @MainActor in await state.open(u); selection = "Design" } } }
            return true
        }
        .alert("Unable to open design",isPresented:Binding(get:{state.error != nil},set:{ if !$0 { state.error = nil } })) { Button("OK") { state.error = nil } } message: { Text(state.error ?? "") }
        .task(id:state.playing) {
            while state.playing && !Task.isCancelled {
                try? await Task.sleep(for:.milliseconds(40))
                state.progress = min(1,state.progress + 0.005 * state.speed)
                if state.progress >= 1 { state.playing = false }
            }
        }
    }
}
@main struct HoopPreviewApp: App {
    @State private var state = Inspector()
    var body: some Scene {
        WindowGroup {
            Workspace(state:state).frame(minWidth:850,minHeight:550)
                .onOpenURL { u in Task { await state.open(u) } }
                .onContinueUserActivity(CSSearchableItemActionType) { activity in
                    if let id = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
                       let url = URL(string:id) { Task { await state.open(url) } }
                }
        }.commands {
            CommandGroup(replacing:.newItem) { Button("Open design…") { state.pick() }.keyboardShortcut("o") }
        }
    }
}
