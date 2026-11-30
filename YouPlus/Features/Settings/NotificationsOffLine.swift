import SwiftUI
import UIKit

/// Shown in Settings under "Check-in time" when the iOS notification
/// authorization is `.denied`. SPEC §4.
struct NotificationsOffLine: View {
    var body: some View {
        HStack(spacing: 6) {
            Text("Notifications are off")
                .foregroundStyle(Color.warning)
            Button("Open iPhone Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.textSecondary)
            .underline()
        }
        .font(.small)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Dark") {
    NotificationsOffLine()
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    NotificationsOffLine()
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.light)
}
