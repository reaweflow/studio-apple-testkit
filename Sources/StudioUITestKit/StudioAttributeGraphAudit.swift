import Foundation

/// Pure-Foundation runtime log auditor catching SwiftUI AttributeGraph cycles,
/// observation feedback loops, and KVS client bugs emitted during UI smoke tests.
public enum StudioAttributeGraphAudit {
    /// Default high-signal runtime diagnostic patterns that indicate severe SwiftUI/UIKit defects.
    public static let defaultForbiddenPatterns: [String] = [
        "AttributeGraph: cycle",
        "UIObservationTrackingFeedbackLoopDetected",
        "BUG IN CLIENT OF KVS",
        "Publishing changes from within view updates",
    ]

    public struct Hit: Sendable, Equatable, CustomStringConvertible {
        public let pattern: String
        public let lineNumber: Int
        public let line: String

        public var description: String {
            "line \(lineNumber) [\(pattern)]: \(line)"
        }

        public init(pattern: String, lineNumber: Int, line: String) {
            self.pattern = pattern
            self.lineNumber = lineNumber
            self.line = line
        }
    }

    public struct AuditResult: Sendable, Equatable {
        public let hits: [Hit]

        public var isClean: Bool { hits.isEmpty }

        public init(hits: [Hit]) {
            self.hits = hits
        }
    }

    public struct AuditFailure: Error, CustomStringConvertible, Sendable {
        public let hits: [Hit]

        public var description: String {
            let preview = hits.prefix(10).map(\.description).joined(separator: "\n")
            return "StudioAttributeGraphAudit detected \(hits.count) runtime violation(s):\n\(preview)"
        }

        public init(hits: [Hit]) {
            self.hits = hits
        }
    }

    /// Scan captured simulator/app console output for forbidden runtime patterns.
    public static func audit(
        logOutput: String,
        patterns: [String] = defaultForbiddenPatterns,
        ignoredSubstrings: [String] = []
    ) -> AuditResult {
        var hits: [Hit] = []
        let lines = logOutput.components(separatedBy: .newlines)
        for (index, rawLine) in lines.enumerated() {
            guard !rawLine.isEmpty else { continue }
            if ignoredSubstrings.contains(where: { !$0.isEmpty && rawLine.contains($0) }) {
                continue
            }
            for pattern in patterns where !pattern.isEmpty {
                if rawLine.contains(pattern) {
                    hits.append(
                        Hit(
                            pattern: pattern,
                            lineNumber: index + 1,
                            line: rawLine.trimmingCharacters(in: .whitespaces)
                        )
                    )
                    break
                }
            }
        }
        return AuditResult(hits: hits)
    }

    /// Assert that `logOutput` contains zero forbidden runtime diagnostics; throws `AuditFailure` otherwise.
    public static func assertClean(
        logOutput: String,
        patterns: [String] = defaultForbiddenPatterns,
        ignoredSubstrings: [String] = []
    ) throws {
        let result = audit(
            logOutput: logOutput,
            patterns: patterns,
            ignoredSubstrings: ignoredSubstrings
        )
        guard result.isClean else {
            throw AuditFailure(hits: result.hits)
        }
    }
}
