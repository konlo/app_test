import Foundation

// MARK: - SwiftUI Stubs for CLI
// This allows shared GameState and GameEngine to compile in a CLI target.

#if IS_CLI
public func withAnimation<Result>(_ animation: Any? = nil, _ body: () throws -> Result) rethrows -> Result {
    return try body()
}

public struct Animation {
    public static func spring(response: Double = 0.5, dampingFraction: Double = 0.8, blendDuration: Double = 0) -> Animation {
        return Animation()
    }
}

public struct Color: Codable, Equatable {
    public static let white = Color()
    public static let black = Color()
    public static let yellow = Color()
    public static let red = Color()
    public static let green = Color()
    public static let blue = Color()
    public static let clear = Color()
}

public struct CGPoint: Codable, Equatable {
    public var x: Double
    public var y: Double
    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public protocol ObservableObject: AnyObject {}

@propertyWrapper
public struct Published<Value> {
    public var wrappedValue: Value
    public init(wrappedValue: Value) {
        self.wrappedValue = wrappedValue
    }
    public var projectedValue: Published<Value> { self }
}

// MARK: - SoundManager Stub
public class SoundManager {
    public static let shared = SoundManager()
    private init() {}
    
    public enum SoundType: String, CaseIterable {
        case flip, stick, match, boom, dadak, go, stop, win, lose, shuck, puk, start
    }
    
    public func play(_ type: SoundType) {
        // No-op in CLI
    }
}
#endif
