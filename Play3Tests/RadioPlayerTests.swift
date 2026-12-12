import NowPlaying
import Testing

@testable import Play3

@MainActor
private final class TestStream: RadioStream {
  var report: (@MainActor (StreamEvent) -> Void)?
  var stops = 0

  func start(_ report: @escaping @MainActor (StreamEvent) -> Void) {
    self.report = report
  }

  func stop() {
    // Keep the callback to simulate an event already queued before disconnection.
    stops += 1
  }
}

@MainActor
struct RadioPlayerTests {
  @Test func waitsForPlayAndIgnoresDuplicateCommands() {
    var connections = 0
    let stream = TestStream()
    let radio = RadioPlayer {
      connections += 1
      return stream
    }
    radio.pause()
    #expect(connections == 0)
    #expect(radio.content == nil)
    #expect(radio.playbackSnapshot == nil)

    radio.play()
    radio.play()
    #expect(radio.state == .connecting)
    #expect(radio.playbackSnapshot == MediaPlaybackSnapshot(state: .buffering))
    stream.report?(.playing)
    radio.play()
    #expect(connections == 1)
    #expect(radio.state == .live)
    #expect(radio.playbackSnapshot == MediaPlaybackSnapshot(state: .playing()))
    #expect((radio.content as? RadioContent)?.stationName == "Couleur 3")

    radio.pause()
    radio.pause()
    #expect(stream.stops == 1)
    #expect(radio.state == .paused)
    #expect(radio.playbackSnapshot == MediaPlaybackSnapshot(state: .paused))
  }

  @Test func pauseWhileConnectingDiscardsTheStream() {
    let first = TestStream()
    let next = TestStream()
    var stream = first
    let radio = RadioPlayer { stream }
    radio.toggle()
    radio.toggle()
    #expect(first.stops == 1)
    first.report?(.playing)
    #expect(radio.state == .paused)

    stream = next
    radio.toggle()
    first.report?(.failed)
    #expect(radio.state == .connecting)
    next.report?(.playing)
    #expect(radio.state == .live)
  }

  @Test func interruptedStreamCanBeRetried() {
    let first = TestStream()
    let retry = TestStream()
    var stream = first
    let radio = RadioPlayer { stream }
    radio.play()
    first.report?(.playing)
    first.report?(.buffering)
    #expect(radio.state == .connecting)
    first.report?(.failed)
    #expect(first.stops == 1)
    #expect(radio.state == .failed)
    #expect(radio.playbackSnapshot == MediaPlaybackSnapshot(state: .stopped))

    stream = retry
    radio.play()
    retry.report?(.playing)
    #expect(radio.state == .live)
  }
}
