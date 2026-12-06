import SwiftUI
import UIKit

/// Thin `UIActivityViewController` wrapper. Used by Settings (export) and
/// Day done (share this roast).
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
