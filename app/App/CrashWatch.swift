import Foundation
import MetricKit

/// Counts crashes and hangs that iOS reports on the next launch (MetricKit), as anonymous
/// «app_crashed» / «app_hang» events with the exception type only — same idea as Android.
final class CrashWatch: NSObject, MXMetricManagerSubscriber {
    static let shared = CrashWatch()

    func start() { MXMetricManager.shared.add(self) }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        for p in payloads {
            for c in p.crashDiagnostics ?? [] {
                let kind = c.exceptionType.map { "exc\($0)" } ?? c.signal.map { "sig\($0)" } ?? "unknown"
                Stats.event("app_crashed", kind)
            }
            for _ in p.hangDiagnostics ?? [] { Stats.event("app_hang") }
        }
    }
}
