import CoreGraphics
import Foundation
import Testing
@testable import StudioUITestKit

@Suite("StudioUITestKit Core Checks")
struct StudioUITestKitTests {
    @Test("iOS orthogonal matrix exposes 5 canonical cells")
    func iosMatrixShape() {
        let matrix = StudioSnapshotMatrix.iosStandard
        #expect(matrix.count == 5)
        #expect(matrix.map(\.name) == [
            "standard-light",
            "standard-dark",
            "ax3-dynamic-type",
            "reduce-transparency",
            "adaptive-wide",
        ])
        #expect(matrix[2].dynamicTypeSize == .accessibility3)
        #expect(matrix[3].reduceTransparency == true)
        #expect(matrix[3].increasedContrast == true)
        #expect(matrix[4].horizontalClass == .regular)
    }

    @Test("Accessibility filter ignores keyboard frame, nil elements, and ticketed exemptions")
    func accessibilityFilterRules() {
        let kb = CGRect(x: 0, y: 500, width: 390, height: 344)
        #expect(
            StudioAccessibilityAuditFilter.shouldIgnore(
                screen: "chat",
                elementFrame: nil,
                elementIdentifier: "missing",
                compactDescription: "No element"
            )
        )
        #expect(
            StudioAccessibilityAuditFilter.shouldIgnore(
                screen: "chat",
                elementFrame: CGRect(x: 10, y: 520, width: 40, height: 40),
                elementIdentifier: "key.a",
                compactDescription: "Hit region too small",
                keyboardFrame: kb
            )
        )
        let exemption = StudioAccessibilityExemption(
            screen: "chat",
            elementIdentifier: "badge.count",
            ticketRef: "UI-101",
            reason: "Compact numeric badge fixed by design"
        )
        #expect(
            StudioAccessibilityAuditFilter.shouldIgnore(
                screen: "chat",
                elementFrame: CGRect(x: 10, y: 10, width: 20, height: 20),
                elementIdentifier: "badge.count",
                compactDescription: "Hit region too small",
                keyboardFrame: kb,
                exemptions: [exemption]
            )
        )
        #expect(
            !StudioAccessibilityAuditFilter.shouldIgnore(
                screen: "chat",
                elementFrame: CGRect(x: 10, y: 10, width: 20, height: 20),
                elementIdentifier: "send.button",
                compactDescription: "Hit region too small",
                keyboardFrame: kb,
                exemptions: [exemption]
            )
        )
    }

    @Test("AttributeGraph log auditor catches cycles and passes clean logs")
    func attributeGraphLogAudit() throws {
        let cleanLog = "2026-12-30 INFO App launched cleanly\n2026-12-30 INFO Smoke passed\n"
        try StudioAttributeGraphAudit.assertClean(logOutput: cleanLog)

        let badLog = "INFO step 1\n=== AttributeGraph: cycle detected through attribute 123 ===\n"
        let result = StudioAttributeGraphAudit.audit(logOutput: badLog)
        #expect(!result.isClean)
        #expect(result.hits.count == 1)
        #expect(result.hits[0].lineNumber == 2)
    }
}
