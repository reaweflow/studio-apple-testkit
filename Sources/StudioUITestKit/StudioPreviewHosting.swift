import Foundation
import SwiftUI

#if canImport(UIKit) && !os(watchOS)
import UIKit

/// Container `UIViewController` that fixes headless SwiftUI `NavigationStack` snapshot rendering
/// on iOS 26/27.
///
/// Snapshot harnesses often host view controllers in an offscreen `UIWindow` without an attached
/// `UIWindowScene`. On iOS 27 this causes `NavigationStack` to reserve a blank large-title header
/// and `sizeThatFits` to apply spurious window safe-area insets.
///
/// `SceneAttachingViewController` disables automatic safe-area region propagation on the inner
/// `UIHostingController` and binds the hosting window to an active `UIWindowScene` when moved
/// into a window hierarchy.
@MainActor
public final class SceneAttachingViewController<Content: View>: UIViewController {
    public let hostingController: UIHostingController<Content>

    public init(rootView: Content) {
        let hosting = UIHostingController(rootView: rootView)
        if #available(iOS 16.4, tvOS 16.4, *) {
            hosting.safeAreaRegions = []
        }
        self.hostingController = hosting
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        addChild(hostingController)
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false
        hostingController.view.backgroundColor = .clear
        view.addSubview(hostingController.view)
        NSLayoutConstraint.activate([
            hostingController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hostingController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hostingController.view.topAnchor.constraint(equalTo: view.topAnchor),
            hostingController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        hostingController.didMove(toParent: self)
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        attachWindowSceneIfNeeded()
    }

    public override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)
        attachWindowSceneIfNeeded()
    }

    /// Ensures the offscreen hosting window is associated with an active `UIWindowScene`.
    public func attachWindowSceneIfNeeded() {
        guard let window = view.window, window.windowScene == nil else {
            return
        }
        let activeScene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first

        if let activeScene {
            window.windowScene = activeScene
            view.setNeedsLayout()
            view.layoutIfNeeded()
        }
    }
}

/// Concrete wrapper view applying a `StudioSnapshotCase` configuration without `AnyView` erasure.
public struct StudioConfiguredPreview<Content: View>: View {
    private let content: Content
    private let spec: StudioSnapshotCase

    public init(spec: StudioSnapshotCase, content: Content) {
        self.spec = spec
        self.content = content
    }

    public var body: some View {
        content
            .studioSnapshotConfigured(for: spec)
            .frame(width: spec.size.width, height: spec.size.height)
    }
}

/// Convenience namespace for constructing headless preview hosts across platforms.
public enum StudioPreviewHosting {
    /// Wrap a SwiftUI view configured for `spec` inside `SceneAttachingViewController`.
    @MainActor
    public static func makeViewController<Content: View>(
        for view: Content,
        spec: StudioSnapshotCase
    ) -> SceneAttachingViewController<StudioConfiguredPreview<Content>> {
        let controller = SceneAttachingViewController(
            rootView: StudioConfiguredPreview(spec: spec, content: view)
        )
        controller.preferredContentSize = spec.size
        return controller
    }
}

#elseif canImport(AppKit)
import AppKit

/// Concrete wrapper view applying a `StudioSnapshotCase` configuration without `AnyView` erasure.
public struct StudioConfiguredPreview<Content: View>: View {
    private let content: Content
    private let spec: StudioSnapshotCase

    public init(spec: StudioSnapshotCase, content: Content) {
        self.spec = spec
        self.content = content
    }

    public var body: some View {
        content
            .studioSnapshotConfigured(for: spec)
            .frame(width: spec.size.width, height: spec.size.height)
    }
}

/// Convenience namespace for constructing deterministic macOS preview hosts.
public enum StudioPreviewHosting {
    /// Wrap a SwiftUI view configured for `spec` inside an `NSHostingController`.
    @MainActor
    public static func makeViewController<Content: View>(
        for view: Content,
        spec: StudioSnapshotCase
    ) -> NSHostingController<StudioConfiguredPreview<Content>> {
        let controller = NSHostingController(
            rootView: StudioConfiguredPreview(spec: spec, content: view)
        )
        controller.preferredContentSize = spec.size
        return controller
    }
}
#endif
