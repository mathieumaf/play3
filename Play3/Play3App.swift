import AppKit
import NowPlaying
import SwiftUI

@main
struct Play3App: App {
  @State private var radio = RadioPlayer()
  @State private var session: MediaSession<RadioPlayer>?

  var body: some Scene {
    MenuBarExtra {
      RadioPanel(state: radio.state, track: radio.track, toggle: toggle)
    } label: {
      Image(systemName: radio.state == .live ? "radio.fill" : "radio")
        .accessibilityLabel("Play3")
    }
    .menuBarExtraStyle(.window)
  }

  private func toggle() {
    radio.toggle()
    guard radio.state.isActive else { return }

    // Register only after the first user action. Keep the session through pauses.
    let current = session ?? MediaSession(radio)
    session = current
    if !current.isApplicationPrimary {
      Task { try? await current.requestToBecomeApplicationPrimary() }
    }
  }
}

private struct RadioPanel: View {
  let state: RadioPlayer.State
  let track: Track?
  let toggle: () -> Void
  @State private var searchFailed = false

  private func openSearch(_ url: URL) async {
    // A universal link can open Music with an empty search. Target the default browser directly.
    let workspace = NSWorkspace.shared
    guard let browser = workspace.urlForApplication(toOpen: URL(string: "https:")!) else {
      searchFailed = true
      return
    }
    do {
      _ = try await workspace.open([url], withApplicationAt: browser, configuration: .init())
    } catch {
      searchFailed = true
    }
  }

  private var status: String {
    switch state {
    case .idle: "Ready"
    case .connecting: "Connecting…"
    case .live: "Live"
    case .paused: "Paused"
    case .failed: "Can’t connect"
    }
  }

  private var action: (title: String, icon: String) {
    switch state {
    case .failed: ("Retry", "arrow.clockwise")
    case .connecting, .live: ("Pause", "pause.fill")
    case .idle, .paused: ("Play", "play.fill")
    }
  }

  var body: some View {
    VStack(spacing: 12) {
      HStack(spacing: 12) {
        Image(systemName: "antenna.radiowaves.left.and.right")
          .font(.system(size: 24, weight: .medium))
          .foregroundStyle(.white)
          .frame(width: 48, height: 48)
          .background(.pink.gradient, in: .rect(cornerRadius: 12))
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 3) {
          Text("Couleur 3").font(.headline)
          HStack(spacing: 5) {
            if state == .live {
              Circle().fill(.pink).frame(width: 7, height: 7)
            } else if state == .connecting {
              ProgressView().controlSize(.mini)
            }
            Text(status).font(.callout).foregroundStyle(.secondary)
          }
        }
        Spacer()
        Button(action.title, systemImage: action.icon, action: toggle)
          .labelStyle(.iconOnly)
          .buttonStyle(.borderedProminent)
          .buttonBorderShape(.circle)
          .controlSize(.extraLarge)
          .tint(.pink)
          .help(action.title)
      }
      if let track, let url = track.appleMusicSearchURL {
        Button {
          Task { await openSearch(url) }
        } label: {
          VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: track.title)
              .font(.headline)
              .lineLimit(2)
            Text(verbatim: track.artist)
              .foregroundStyle(.secondary)
              .lineLimit(1)
            Label("Search in Apple Music", systemImage: "arrow.up.right")
              .font(.callout)
              .foregroundStyle(.pink)
              .padding(.top, 3)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("\(track.title) — \(track.artist)\nOpen in your default browser")
      }
      Divider()
      Button {
        NSApplication.shared.terminate(nil)
      } label: {
        HStack {
          Text("Quit Play3")
          Spacer()
          Text("⌘Q").foregroundStyle(.secondary).accessibilityHidden(true)
        }
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .keyboardShortcut("q")
    }
    .padding()
    .frame(width: 276)
    .alert("Couldn’t open your browser", isPresented: $searchFailed) {
      Button("OK") {}
    }
  }
}
