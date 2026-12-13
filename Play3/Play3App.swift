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
  @State private var lookingUp: Track?
  @State private var failure: String?

  private func openInMusic(_ track: Track) async {
    guard lookingUp == nil else { return }
    let workspace = NSWorkspace.shared
    guard let music = workspace.urlForApplication(withBundleIdentifier: AppleMusic.bundleIdentifier)
    else {
      failure = "Apple Music isn’t installed on this Mac."
      return
    }
    lookingUp = track
    defer { lookingUp = nil }
    let destination: URL?
    do {
      destination = try await AppleMusic.destination(for: track)
    } catch {
      failure = "Play3 couldn’t reach Apple Music. Check your connection and try again."
      return
    }
    guard let destination else {
      failure = "“\(track.title)” by \(track.artist) isn’t in the Apple Music catalog."
      return
    }
    // Hand the catalog link to Music explicitly. It ignores the query of search links.
    do {
      _ = try await workspace.open([destination], withApplicationAt: music, configuration: .init())
    } catch {
      failure = "Apple Music couldn’t open the link."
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
      if let track {
        Button {
          Task { await openInMusic(track) }
        } label: {
          VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: track.title)
              .font(.headline)
              .lineLimit(2)
            Text(verbatim: track.artist)
              .foregroundStyle(.secondary)
              .lineLimit(1)
            HStack(spacing: 5) {
              Label("Open in Apple Music", systemImage: "arrow.up.right")
              if lookingUp == track {
                ProgressView().controlSize(.mini)
              }
            }
            .font(.callout)
            .foregroundStyle(.pink)
            .padding(.top, 3)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(lookingUp != nil)
        .help("\(track.title) — \(track.artist)\nOpen the song in the Music app")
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
    .alert(
      "Couldn’t open Apple Music",
      isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
    ) {
      Button("OK") {}
    } message: {
      Text(verbatim: failure ?? "")
    }
  }
}
