import NowPlaying
import Observation

@MainActor
protocol RadioStream: AnyObject {
  func start(_ report: @escaping @MainActor (StreamEvent) -> Void)
  func stop()
}

enum StreamEvent {
  case buffering, playing, failed
  case track(Track?)
}

@Observable
@MainActor
final class RadioPlayer: MediaSessionRepresentable {
  enum State {
    case idle, connecting, live, paused, failed

    var isActive: Bool { self == .connecting || self == .live }
  }

  private(set) var state = State.idle
  private var streamTrack: Track?
  var track: Track? { state == .live ? streamTrack : nil }
  private let makeStream: () -> any RadioStream
  @ObservationIgnored private var stream: (any RadioStream)?

  init(makeStream: @escaping () -> any RadioStream = { LiveStream() }) {
    self.makeStream = makeStream
  }

  func play() {
    guard !state.isActive else { return }
    state = .connecting
    let current = makeStream()
    stream = current
    current.start { [weak self, weak current] event in
      // AVFoundation can still deliver queued events after a pause or retry.
      guard let self, let current, self.stream === current else { return }
      switch event {
      case .buffering: self.state = .connecting
      case .playing: self.state = .live
      case .track(let track): self.streamTrack = track
      case .failed: self.disconnect(.failed)
      }
    }
  }

  func pause() {
    guard state.isActive else { return }
    disconnect(.paused)
  }

  func toggle() {
    if state.isActive { pause() } else { play() }
  }

  private func disconnect(_ next: State) {
    let previous = stream
    stream = nil
    streamTrack = nil
    state = next
    previous?.stop()
  }

  // MARK: - Now Playing

  let id = "couleur3"
  var content: (any MediaContentRepresentable)? {
    guard state != .idle else { return nil }
    return RadioContent(
      id: id, stationName: "Couleur 3",
      programName: track.map { "\($0.artist) — \($0.title)" },
      duration: .live, artwork: nil)
  }

  var playbackSnapshot: MediaPlaybackSnapshot? {
    switch state {
    case .idle: nil
    case .connecting: MediaPlaybackSnapshot(state: .buffering)
    case .live: MediaPlaybackSnapshot(state: .playing())
    case .paused: MediaPlaybackSnapshot(state: .paused)
    case .failed: MediaPlaybackSnapshot(state: .stopped)
    }
  }

  var commands: [MediaCommand] {
    [
      .play { @Sendable in await self.play() },
      .pause { @Sendable in await self.pause() },
      .togglePlayPause { @Sendable in await self.toggle() },
    ]
  }
}
