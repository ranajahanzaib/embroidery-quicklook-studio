import EmbroideryCore
import Foundation

public enum HoopShape: String, Codable, CaseIterable, Sendable {
    case rectangle, circle
}

public struct Hoop: Codable, Sendable, Identifiable {
    public var id: UUID
    /// Nominal outer dimensions in millimeters.
    public var width: Double
    public var height: Double
    /// Machine's usable area before the safety margin. Defaults to nominal dimensions.
    public var usableWidth: Double
    public var usableHeight: Double
    public var margin: Double
    public var shape: HoopShape

    public init(width: Double, height: Double, usableWidth: Double? = nil, usableHeight: Double? = nil,
                margin: Double = 0, shape: HoopShape = .rectangle) {
        id = UUID()
        self.width = width; self.height = height
        self.usableWidth = usableWidth ?? width; self.usableHeight = usableHeight ?? height
        self.margin = margin; self.shape = shape
    }
    public static let common = [(100.0,100.0),(130,180),(140,200),(160,260),(200,200),(200,300),(240,360)]
    public func evaluate(_ bounds: Bounds) -> HoopEvaluation {
        guard [width,height,usableWidth,usableHeight,margin].allSatisfy(\.isFinite),
              margin >= 0, width >= usableWidth, height >= usableHeight,
              usableWidth > 2 * margin, usableHeight > 2 * margin,
              bounds.width > 0, bounds.height > 0,
              shape != .circle || abs(usableWidth - usableHeight) < 0.001 else {
            return HoopEvaluation(status:.unknown)
        }
        let w = usableWidth - 2 * margin, h = usableHeight - 2 * margin
        let dw = bounds.width, dh = bounds.height
        func contains(_ x: Double, _ y: Double) -> Bool {
            if shape == .circle { return hypot(x,y) <= w }
            return x <= w && y <= h
        }
        let original = contains(dw,dh), rotated = contains(dh,dw)
        let dx = w - dw, dy = h - dh
        let clearance = shape == .circle ? (w - hypot(dw,dh)) / 2 : min(dx,dy) / 2
        let status: Fit = original ? (clearance < 2 ? .limited : .fits) : rotated ? .rotated : .no
        return HoopEvaluation(status:status, horizontalClearance:dx, verticalClearance:dy,
                              centerOffsetX:-Double(bounds.minX + bounds.maxX) / 20,
                              centerOffsetY:-Double(bounds.minY + bounds.maxY) / 20,
                              safetyMarginViolated:!original && {
                                  if shape == .circle { return hypot(dw,dh) <= usableWidth }
                                  return dw <= usableWidth && dh <= usableHeight
                              }())
    }
    public func fit(_ bounds: Bounds) -> Fit { evaluate(bounds).status }
}

public struct HoopEvaluation: Sendable {
    public let status: Fit
    /// Total remaining space on each axis, before centering.
    public var horizontalClearance: Double = 0
    public var verticalClearance: Double = 0
    /// Translation in millimeters to center the original stitch coordinates.
    public var centerOffsetX: Double = 0
    public var centerOffsetY: Double = 0
    public var safetyMarginViolated = false
}

public enum Fit: String, Sendable {
    case fits = "Fits"
    case limited = "Fits with limited clearance"
    case rotated = "Fits when rotated"
    case no = "Does not fit"
    case unknown = "Cannot determine"
}
