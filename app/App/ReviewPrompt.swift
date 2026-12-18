import StoreKit
import UIKit

/// Asks for an App Store rating only after real use: on the 7th distinct day the app was opened,
/// then at most once every 120 days, and never during the first launch of a day's session rush
/// (waits 20 s on screen). iOS itself still decides whether to show the sheet.
@MainActor
enum ReviewPrompt {
    private static let d = UserDefaults.standard

    static func appBecameActive() {
        let today = Calendar(identifier: .gregorian).startOfDay(for: Date()).timeIntervalSince1970
        if d.double(forKey: "review.lastDay") != today {
            d.set(today, forKey: "review.lastDay")
            d.set(d.integer(forKey: "review.days") + 1, forKey: "review.days")
        }
        let last = d.double(forKey: "review.askedAt")
        guard d.integer(forKey: "review.days") >= 7, Date().timeIntervalSince1970 - last > 120 * 86_400 else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 20_000_000_000)
            guard UIApplication.shared.applicationState == .active,
                  let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
            else { return }
            d.set(Date().timeIntervalSince1970, forKey: "review.askedAt")
            AppStore.requestReview(in: scene)
            Stats.event("review_prompt")
        }
    }
}
