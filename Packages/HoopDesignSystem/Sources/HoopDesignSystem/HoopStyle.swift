import SwiftUI

public enum HoopStyle {
    public static let canvas = Color(red: 17/255.0, green: 19/255.0, blue: 21/255.0)
    public static let accent = Color(red: 125/255.0, green: 211/255.0, blue: 192/255.0)
    public static let surface = Color(red: 28/255.0, green: 32/255.0, blue: 37/255.0)
}

public enum MeasurementUnit: String, CaseIterable, Sendable {
    case millimeters, inches
    public func display(_ millimeters: Double) -> String {
        let value = self == .inches ? millimeters / 25.4 : millimeters
        return value.formatted(.number.precision(.fractionLength(0...2))) + (self == .inches ? " in" : " mm")
    }
}
