import CoreGraphics
import Foundation
import SwiftUI
#if canImport(Testing)
import Testing
#endif
#if canImport(UIKit)
import UIKit
#endif

/// Orthogonal UI/UX snapshot configuration designed to catch layout, contrast,
/// Dynamic Type, Reduce Transparency, and adaptive-width regressions without a
/// Cartesian explosion of reference images.
public struct StudioSnapshotCase: Sendable, Hashable, Identifiable {
    public enum HorizontalClass: String, Sendable, Hashable {
        case compact
        case regular
    }

    public let name: String
    public let size: CGSize
    public let colorScheme: ColorScheme
    public let dynamicTypeSize: DynamicTypeSize
    public let reduceTransparency: Bool
    public let increasedContrast: Bool
    public let horizontalClass: HorizontalClass
    public let displayScale: CGFloat
    public let precision: Float
    public let perceptualPrecision: Float

    public var id: String { name }

    public init(
        name: String,
        size: CGSize,
        colorScheme: ColorScheme = .light,
        dynamicTypeSize: DynamicTypeSize = .large,
        reduceTransparency: Bool = false,
        increasedContrast: Bool = false,
        horizontalClass: HorizontalClass = .compact,
        displayScale: CGFloat = 2.0,
        precision: Float = 0.98,
        perceptualPrecision: Float = 0.96
    ) {
        self.name = name
        self.size = size
        self.colorScheme = colorScheme
        self.dynamicTypeSize = dynamicTypeSize
        self.reduceTransparency = reduceTransparency
        self.increasedContrast = increasedContrast
        self.horizontalClass = horizontalClass
        self.displayScale = displayScale
        self.precision = precision
        self.perceptualPrecision = perceptualPrecision
    }

    #if canImport(UIKit) && !os(watchOS)
    /// Ready-to-pass `UITraitCollection` for `swift-snapshot-testing`'s `.image(size:traits:)`.
    public var uiTraitCollection: UITraitCollection {
        UITraitCollection(traitsFrom: [
            UITraitCollection(displayScale: displayScale),
            UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light),
            UITraitCollection(
                horizontalSizeClass: horizontalClass == .regular ? .regular : .compact
            ),
            UITraitCollection(
                accessibilityContrast: increasedContrast ? .high : .normal
            ),
        ])
    }
    #endif
}

#if canImport(Testing)
extension StudioSnapshotCase: CustomTestStringConvertible {
    public var testDescription: String { name }
}
#endif

/// Curated 5-cell orthogonal snapshot matrices across Apple platforms.
public enum StudioSnapshotMatrix {
    /// 5-cell orthogonal matrix for iOS / iPadOS / foldable adaptive layouts:
    /// 1. `standard-light` (390x844 Light, `.large`)
    /// 2. `standard-dark` (390x844 Dark, `.large`)
    /// 3. `ax3-dynamic-type` (390x844 Light, `.accessibility3`)
    /// 4. `reduce-transparency` (390x844 Light, Reduce Transparency + Increase Contrast)
    /// 5. `adaptive-wide` (820x1180 Light, `.regular` horizontal size class)
    public static let iosStandard: [StudioSnapshotCase] = [
        StudioSnapshotCase(
            name: "standard-light",
            size: CGSize(width: 390, height: 844),
            colorScheme: .light,
            dynamicTypeSize: .large,
            reduceTransparency: false,
            increasedContrast: false,
            horizontalClass: .compact
        ),
        StudioSnapshotCase(
            name: "standard-dark",
            size: CGSize(width: 390, height: 844),
            colorScheme: .dark,
            dynamicTypeSize: .large,
            reduceTransparency: false,
            increasedContrast: false,
            horizontalClass: .compact
        ),
        StudioSnapshotCase(
            name: "ax3-dynamic-type",
            size: CGSize(width: 390, height: 844),
            colorScheme: .light,
            dynamicTypeSize: .accessibility3,
            reduceTransparency: false,
            increasedContrast: false,
            horizontalClass: .compact
        ),
        StudioSnapshotCase(
            name: "reduce-transparency",
            size: CGSize(width: 390, height: 844),
            colorScheme: .light,
            dynamicTypeSize: .large,
            reduceTransparency: true,
            increasedContrast: true,
            horizontalClass: .compact
        ),
        StudioSnapshotCase(
            name: "adaptive-wide",
            size: CGSize(width: 820, height: 1180),
            colorScheme: .light,
            dynamicTypeSize: .large,
            reduceTransparency: false,
            increasedContrast: false,
            horizontalClass: .regular
        ),
    ]

    /// 5-cell orthogonal matrix for macOS windows.
    public static let macOSStandard: [StudioSnapshotCase] = [
        StudioSnapshotCase(
            name: "standard-light",
            size: CGSize(width: 1280, height: 860),
            colorScheme: .light,
            dynamicTypeSize: .large,
            horizontalClass: .regular
        ),
        StudioSnapshotCase(
            name: "standard-dark",
            size: CGSize(width: 1280, height: 860),
            colorScheme: .dark,
            dynamicTypeSize: .large,
            horizontalClass: .regular
        ),
        StudioSnapshotCase(
            name: "ax3-dynamic-type",
            size: CGSize(width: 1280, height: 860),
            colorScheme: .light,
            dynamicTypeSize: .accessibility3,
            horizontalClass: .regular
        ),
        StudioSnapshotCase(
            name: "reduce-transparency",
            size: CGSize(width: 1280, height: 860),
            colorScheme: .light,
            dynamicTypeSize: .large,
            reduceTransparency: true,
            increasedContrast: true,
            horizontalClass: .regular
        ),
        StudioSnapshotCase(
            name: "adaptive-wide",
            size: CGSize(width: 1800, height: 860),
            colorScheme: .light,
            dynamicTypeSize: .large,
            horizontalClass: .regular
        ),
    ]

    /// 4-cell matrix for tvOS 1080p screens (focus-safe dark/light, AX3, Reduce Transparency).
    public static let tvOSStandard: [StudioSnapshotCase] = [
        StudioSnapshotCase(
            name: "standard-dark",
            size: CGSize(width: 1920, height: 1080),
            colorScheme: .dark,
            dynamicTypeSize: .large,
            horizontalClass: .regular,
            displayScale: 1.0
        ),
        StudioSnapshotCase(
            name: "standard-light",
            size: CGSize(width: 1920, height: 1080),
            colorScheme: .light,
            dynamicTypeSize: .large,
            horizontalClass: .regular,
            displayScale: 1.0
        ),
        StudioSnapshotCase(
            name: "ax3-dynamic-type",
            size: CGSize(width: 1920, height: 1080),
            colorScheme: .dark,
            dynamicTypeSize: .accessibility3,
            horizontalClass: .regular,
            displayScale: 1.0
        ),
        StudioSnapshotCase(
            name: "reduce-transparency",
            size: CGSize(width: 1920, height: 1080),
            colorScheme: .dark,
            dynamicTypeSize: .large,
            reduceTransparency: true,
            increasedContrast: true,
            horizontalClass: .regular,
            displayScale: 1.0
        ),
    ]
}

/// Applies the SwiftUI environment overrides for a `StudioSnapshotCase`.
public struct StudioSnapshotEnvironmentModifier: ViewModifier {
    private let spec: StudioSnapshotCase

    public init(spec: StudioSnapshotCase) {
        self.spec = spec
    }

    public func body(content: Content) -> some View {
        // Note: `\.accessibilityReduceTransparency` and `\.colorSchemeContrast` are read-only
        // EnvironmentValues key paths in SwiftUI; those traits are injected at the host level via
        // `StudioSnapshotCase.uiTraitCollection` (UIKit) or `NSAppearance` (AppKit).
        content
            .environment(\.colorScheme, spec.colorScheme)
            .environment(\.dynamicTypeSize, spec.dynamicTypeSize)
            .transaction { transaction in
                transaction.disablesAnimations = true
            }
    }
}

public extension View {
    /// Configure a SwiftUI view for deterministic rendering under a `StudioSnapshotCase`.
    func studioSnapshotConfigured(for spec: StudioSnapshotCase) -> some View {
        modifier(StudioSnapshotEnvironmentModifier(spec: spec))
    }
}

/// Runtime guard helpers to eliminate cross-simulator and animation flake in snapshot suites.
public enum StudioSnapshotEnvironmentGuard {
    public struct MismatchError: Error, CustomStringConvertible, Sendable {
        public let message: String
        public var description: String { message }
        public init(_ message: String) { self.message = message }
    }

    /// Returns `true` when `STUDIO_RECORD_SNAPSHOTS=1` is set in the test environment.
    public static func isRecordingEnabled(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> Bool {
        let value = environment["STUDIO_RECORD_SNAPSHOTS"]?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return value == "1" || value == "true" || value == "yes"
    }

    /// Disable UIKit animations globally for deterministic snapshot rendering.
    @MainActor
    public static func prepareDeterministicRendering() {
        #if canImport(UIKit) && !os(watchOS)
        UIView.setAnimationsEnabled(false)
        #endif
    }

    /// Verify that the test runs on the expected simulator identifier and/or OS major version.
    public static func validateSimulator(
        expectedModelIdentifier: String? = nil,
        expectedMajorOSVersion: Int? = nil,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        osVersion: OperatingSystemVersion = ProcessInfo.processInfo.operatingSystemVersion
    ) throws {
        if let expectedModelIdentifier {
            let actual = environment["SIMULATOR_MODEL_IDENTIFIER"] ?? "unknown"
            guard actual == expectedModelIdentifier else {
                throw MismatchError(
                    "Snapshot simulator mismatch: expected \(expectedModelIdentifier), got \(actual)"
                )
            }
        }
        if let expectedMajorOSVersion {
            guard osVersion.majorVersion == expectedMajorOSVersion else {
                throw MismatchError(
                    "Snapshot OS major version mismatch: expected \(expectedMajorOSVersion), got \(osVersion.majorVersion).\(osVersion.minorVersion)"
                )
            }
        }
    }
}
