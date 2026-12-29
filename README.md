# StudioUITestKit (`studio-apple-testkit`)

Lightweight, zero-dependency Swift Package providing reusable L1/L2 UI & UX test primitives for Apple platforms (iOS 17+, macOS 14+, tvOS 17+, visionOS 1+).

> **Test-target only**: Link `StudioUITestKit` strictly to Unit Test or UI Test targets. Never add it to production App targets so Release binaries remain completely untouched.

## Included Primitives

| Module File | Capability |
|---|---|
| `StudioSnapshotMatrix.swift` | 5-cell orthogonal snapshot matrices (`iosStandard`, `macOSStandard`, `tvOSStandard`), Swift Testing `CustomTestStringConvertible`, `View.studioSnapshotConfigured(for:)`, and deterministic simulator guards (`StudioSnapshotEnvironmentGuard`). |
| `StudioPreviewHosting.swift` | `SceneAttachingViewController` fixing iOS 26/27 `NavigationStack` headless snapshot rendering (`safeAreaRegions = []` + active `UIWindowScene` attachment) and macOS `NSHostingController` helper. |
| `StudioAccessibilityAudit.swift` | De-noised `performStudioAccessibilityAudit(_:screen:profile:exemptions:)` wrapper with 5 high-signal audit types, pre-snapshotted system keyboard frame filtering, and ticket-tracked `StudioAccessibilityExemption`. |
| `StudioAttributeGraphAudit.swift` | Pure-Foundation runtime log auditor catching `AttributeGraph: cycle`, `UIObservationTrackingFeedbackLoopDetected`, `BUG IN CLIENT OF KVS`, and view-update publishing warnings. |

## 5-Line Integration (Test Targets Only)

### SwiftPM (`Package.swift`)

```swift
dependencies: [
    .package(url: "<git-remote-url>/studio-apple-testkit.git", from: "0.1.0"),
],
targets: [
    .testTarget(name: "MyAppUITests", dependencies: [
        "MyApp",
        .product(name: "StudioUITestKit", package: "studio-apple-testkit"),
    ]),
]
```

### XcodeGen (`project.yml`)

```yaml
packages:
  StudioAppleTestKit:
    url: <git-remote-url>/studio-apple-testkit.git
    from: 0.1.0
targets:
  MyAppUITests:
    dependencies:
      - package: StudioAppleTestKit
        product: StudioUITestKit
```

## Quick Usage

### 1. L1 5-Cell Orthogonal Snapshot Matrix (Swift Testing + `swift-snapshot-testing`)

```swift
import SnapshotTesting
import StudioUITestKit
import Testing

@Suite("Core Screen Matrix", .serialized)
@MainActor
struct CoreScreenSnapshotTests {
    init() { StudioSnapshotEnvironmentGuard.prepareDeterministicRendering() }

    @Test("Primary screen matrix", arguments: StudioSnapshotMatrix.iosStandard)
    func primaryMatrix(spec: StudioSnapshotCase) {
        let host = StudioPreviewHosting.makeViewController(for: PrimaryView(), spec: spec)
        assertSnapshot(
            of: host,
            as: .image(size: spec.size, precision: spec.precision, perceptualPrecision: spec.perceptualPrecision, traits: spec.uiTraitCollection),
            named: spec.name
        )
    }
}
```

### 2. L2 De-Noised Accessibility Audit (XCUITest)

```swift
import StudioUITestKit
import XCTest

final class SmokeAccessibilityUITests: XCTestCase {
    @MainActor
    func testPrimaryFlowAccessibility() throws {
        let app = XCUIApplication()
        app.launch()
        try performStudioAccessibilityAudit(app, screen: "home")
    }
}
```

### 3. L2 Runtime AttributeGraph Cycle Audit

```swift
import StudioUITestKit

try StudioAttributeGraphAudit.assertClean(logOutput: capturedSimulatorLog)
```
