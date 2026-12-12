import AppKit
import SwiftUI

@main
struct Play3App: App {
  var body: some Scene {
    MenuBarExtra {
      VStack(alignment: .leading, spacing: 12) {
        Label("Couleur 3", systemImage: "antenna.radiowaves.left.and.right")
          .font(.headline)
        Text("Playback isn’t available in this build.")
          .font(.callout)
          .foregroundStyle(.secondary)
        Divider()
        Button("Quit Play3") {
          NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
      }
      .padding()
      .frame(width: 260, alignment: .leading)
    } label: {
      Image(systemName: "radio")
        .accessibilityLabel("Play3")
    }
    .menuBarExtraStyle(.window)
  }
}
