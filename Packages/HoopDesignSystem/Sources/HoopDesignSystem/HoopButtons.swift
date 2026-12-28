import SwiftUI

public enum HoopButtonRole: Sendable {
    case primary, secondary, quiet
}

/// Padded controls for content areas. System toolbars and menus retain native styling.
public struct HoopActionStyle: ButtonStyle {
    public var role: HoopButtonRole
    public init(_ role: HoopButtonRole = .secondary) { self.role = role }
    public func makeBody(configuration: Configuration) -> some View {
        ActionBody(configuration: configuration, role: role)
    }

    private struct ActionBody: View {
        let configuration: ButtonStyle.Configuration
        let role: HoopButtonRole
        @Environment(\.isEnabled) private var enabled
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.isFocused) private var focused
        @State private var hovering = false
        private var fill: Color {
            if role == .primary { return HoopStyle.accent }
            if role == .quiet { return .primary.opacity(hovering ? 0.09 : 0) }
            return .primary.opacity(hovering ? 0.13 : 0.075)
        }
        var body: some View {
            configuration.label
                .font(.subheadline.weight(.medium))
                .padding(.horizontal,14)
                .padding(.vertical,8)
                .frame(minHeight: Self.minimumHeight)
                .foregroundStyle(role == .primary ? Color(red:0.07,green:0.09,blue:0.10) : .primary)
                .background(fill,in:RoundedRectangle(cornerRadius:9))
                .overlay {
                    RoundedRectangle(cornerRadius:9)
                        .strokeBorder(focused ? Color.accentColor : .primary.opacity(contrast == .increased ? 0.6 : 0.12),
                                      lineWidth:focused ? 2 : 1)
                }
                .contentShape(RoundedRectangle(cornerRadius:9))
                .opacity(!enabled ? 0.45 : configuration.isPressed ? 0.72 : 1)
                .onHover { hovering = $0 }
        }
        static var minimumHeight: CGFloat {
            #if os(iOS)
            44
            #else
            32
            #endif
        }
    }
}

/// A full-width, padded library tile with pointer and keyboard feedback.
public struct HoopTileStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        TileBody(configuration:configuration)
    }
    private struct TileBody: View {
        let configuration: ButtonStyle.Configuration
        @Environment(\.isFocused) private var focused
        @State private var hovering = false
        var body: some View {
            configuration.label
                .padding(12)
                .frame(maxWidth:.infinity,alignment:.leading)
                .background(.primary.opacity(hovering ? 0.11 : 0.055),in:RoundedRectangle(cornerRadius:14)
                )
                .overlay {
                    RoundedRectangle(cornerRadius:14)
                        .strokeBorder(focused ? Color.accentColor : .primary.opacity(hovering ? 0.18 : 0.06),lineWidth:focused ? 2 : 1)
                }
                .contentShape(RoundedRectangle(cornerRadius:14))
                .opacity(configuration.isPressed ? 0.75 : 1)
                .onHover { hovering = $0 }
        }
    }
}
