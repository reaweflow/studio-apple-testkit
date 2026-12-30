import CoreGraphics
import Foundation

/// Ticket-tracked exemption entry for `StudioAccessibilityAudit`.
/// Every exemption must carry a non-empty issue reference and rationale so temporary
/// exceptions never silently turn into permanent blind spots.
public struct StudioAccessibilityExemption: Sendable, Hashable {
    public let screen: String
    public let elementIdentifier: String?
    public let descriptionSubstring: String?
    public let ticketRef: String
    public let reason: String

    public init(
        screen: String,
        elementIdentifier: String? = nil,
        descriptionSubstring: String? = nil,
        ticketRef: String,
        reason: String
    ) {
        self.screen = screen
        self.elementIdentifier = elementIdentifier
        self.descriptionSubstring = descriptionSubstring
        self.ticketRef = ticketRef
        self.reason = reason
    }

    /// Returns `true` when this exemption matches the reported screen, element identifier, and description.
    public func matches(
        screen candidateScreen: String,
        elementIdentifier candidateIdentifier: String,
        compactDescription: String
    ) -> Bool {
        guard !ticketRef.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return false
        }
        guard screen == candidateScreen else {
            return false
        }
        if let expectedID = elementIdentifier, expectedID != candidateIdentifier {
            return false
        }
        if let expectedSub = descriptionSubstring, !compactDescription.contains(expectedSub) {
            return false
        }
        return true
    }
}

/// Platform-neutral de-noising filter rules shared by XCUITest accessibility audits and unit tests.
public enum StudioAccessibilityAuditFilter {
    /// Known noisy system-level diagnostic substrings that cannot be fixed in app code.
    public static let defaultIgnoredDescriptions: [String] = [
        "Dynamic Type font sizes are partially unsupported",
    ]

    /// Decide whether an audit issue should be ignored (returns `true` to suppress/ignore).
    public static func shouldIgnore(
        screen: String,
        elementFrame: CGRect?,
        elementIdentifier: String,
        compactDescription: String,
        keyboardFrame: CGRect = .null,
        exemptions: [StudioAccessibilityExemption] = [],
        ignoredDescriptions: [String] = defaultIgnoredDescriptions
    ) -> Bool {
        // 1. Issues without a backing element cannot be actioned reliably in automated runs.
        guard let elementFrame else {
            return true
        }
        // 2. Ignore system software keyboard controls (outside application ownership).
        if !keyboardFrame.isNull && !keyboardFrame.isEmpty && keyboardFrame.contains(elementFrame) {
            return true
        }
        // 3. Ignore known high-noise Apple framework diagnostics.
        if ignoredDescriptions.contains(where: { !$0.isEmpty && compactDescription.contains($0) }) {
            return true
        }
        // 4. Match explicit ticket-tracked exemptions.
        return exemptions.contains {
            $0.matches(
                screen: screen,
                elementIdentifier: elementIdentifier,
                compactDescription: compactDescription
            )
        }
    }
}

#if canImport(XCTest) && (os(iOS) || os(tvOS) || os(visionOS) || os(macOS))
import XCTest

@available(iOS 17.0, tvOS 17.0, visionOS 1.0, macOS 14.0, *)
public enum StudioAccessibilityAuditProfile {
    /// High-signal, low-noise audit checks validated at scale.
    /// Deliberately excludes `.contrast` and `.textClipped` to avoid false-positive storms over
    /// dynamic media/glass backgrounds (covered deterministically by L1 Reduce Transparency snapshots).
    /// Note: macOS XCTest's `XCUIAccessibilityAuditType` does not define `.dynamicType`, `.trait`, or `.textClipped`.
    #if os(macOS)
    public static let defaultDeNoised: XCUIAccessibilityAuditType = [
        .elementDetection,
        .hitRegion,
        .sufficientElementDescription,
    ]

    /// Strict profile for static forms, settings, and list screens (adds `.parentChild`, `.action`).
    public static let strict: XCUIAccessibilityAuditType = [
        .elementDetection,
        .hitRegion,
        .sufficientElementDescription,
        .parentChild,
        .action,
    ]

    /// Media canvas / glass overlay profile (structural checks, omitting `.contrast`).
    public static let mediaCanvas: XCUIAccessibilityAuditType = [
        .elementDetection,
        .hitRegion,
        .sufficientElementDescription,
        .parentChild,
        .action,
    ]
    #else
    public static let defaultDeNoised: XCUIAccessibilityAuditType = [
        .dynamicType,
        .elementDetection,
        .hitRegion,
        .sufficientElementDescription,
        .trait,
    ]

    /// Strict profile for static forms, settings, and list screens (adds `.parentChild`, `.action`, `.textClipped`).
    public static let strict: XCUIAccessibilityAuditType = [
        .dynamicType,
        .elementDetection,
        .hitRegion,
        .sufficientElementDescription,
        .trait,
        .parentChild,
        .action,
        .textClipped,
    ]

    /// Media canvas / glass overlay profile (7 structural checks, omitting `.contrast` and `.textClipped`).
    public static let mediaCanvas: XCUIAccessibilityAuditType = [
        .dynamicType,
        .elementDetection,
        .hitRegion,
        .sufficientElementDescription,
        .trait,
        .parentChild,
        .action,
    ]
    #endif
}

@available(iOS 17.0, tvOS 17.0, visionOS 1.0, macOS 14.0, *)
@MainActor
public extension XCTestCase {
    /// Run Apple's `performAccessibilityAudit` with pre-snapshotted system keyboard frame filtering,
    /// known framework noise suppression, ticket-tracked exemptions, and structured diagnostic attachments.
    func performStudioAccessibilityAudit(
        _ app: XCUIApplication,
        screen: String,
        profile: XCUIAccessibilityAuditType = StudioAccessibilityAuditProfile.defaultDeNoised,
        exemptions: [StudioAccessibilityExemption] = [],
        ignoredDescriptions: [String] = StudioAccessibilityAuditFilter.defaultIgnoredDescriptions
    ) throws {
        #if os(iOS)
        let keyboardFrame = (try? app.keyboards.firstMatch.snapshot().frame) ?? .null
        #else
        let keyboardFrame: CGRect = .null
        #endif

        try XCTContext.runActivity(named: "Studio A11y Audit: \(screen)") { _ in
            try app.performAccessibilityAudit(for: profile) { issue in
                let element = issue.element
                let ignored = StudioAccessibilityAuditFilter.shouldIgnore(
                    screen: screen,
                    elementFrame: element?.frame,
                    elementIdentifier: element?.identifier ?? "",
                    compactDescription: issue.compactDescription,
                    keyboardFrame: keyboardFrame,
                    exemptions: exemptions,
                    ignoredDescriptions: ignoredDescriptions
                )
                if ignored {
                    return true
                }
                XCTContext.runActivity(named: "A11y Violation [\(screen)]") { activity in
                    let details = [
                        "screen=\(screen)",
                        "type=\(issue.auditType)",
                        "desc=\(issue.compactDescription)",
                        "id=\(element?.identifier ?? "<nil>")",
                        "label=\(element?.label ?? "<nil>")",
                        "frame=\(String(describing: element?.frame))",
                    ].joined(separator: " ")
                    activity.add(XCTAttachment(string: details))
                }
                return false
            }
        }
    }
}
#endif
