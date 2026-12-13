import AVFoundation
import Foundation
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
  @Test func appleMusicLookupKeepsMetadataInOneTerm() throws {
    let track = try #require(Track(streamTitle: "Beyoncé & JAY-Z - A+B #1?x=2&term=100%"))
    let url = try #require(AppleMusic.lookupURL(for: track, region: "CH"))
    let parts = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
    #expect(parts.scheme == "https")
    #expect(parts.host == "itunes.apple.com")
    #expect(parts.path == "/search")
    #expect(
      parts.queryItems == [
        URLQueryItem(name: "term", value: "Beyoncé & JAY-Z A+B #1?x=2&term=100%"),
        URLQueryItem(name: "media", value: "music"),
        URLQueryItem(name: "entity", value: "song"),
        URLQueryItem(name: "limit", value: "10"),
        URLQueryItem(name: "country", value: "CH"),
      ])
    #expect(!url.absoluteString.contains("+"))
    let world = try #require(AppleMusic.lookupURL(for: track, region: "001"))
    #expect(!world.absoluteString.contains("country"))
  }

  @Test func appleMusicPicksTheMatchingSong() throws {
    let track = try #require(Track(streamTitle: "FILTER - Take a picture"))
    let data = Data(
      """
      {"resultCount": 4, "results": [
        {"artistName": "BOYNEXTDOOR", "trackName": "Take a Picture",
         "trackViewUrl": "https://music.apple.com/ch/album/x/1?i=2&uo=4"},
        {"artistName": "Filter", "trackName": "Take a Picture (Live)",
         "trackViewUrl": "https://music.apple.com/ch/album/x/3?i=4&uo=4"},
        {"artistName": "Filter", "trackName": "Take a Picture",
         "trackViewUrl": "https://music.apple.com/ch/album/take-a-picture/5?i=6&uo=4#top"},
        {"artistName": "Filter", "trackName": "Take a Picture",
         "trackViewUrl": "https://music.apple.com/ch/album/take-a-picture/7?i=8"}
      ]}
      """.utf8)
    let url = try AppleMusic.songURL(in: data, for: track)
    #expect(url?.absoluteString == "https://music.apple.com/ch/album/take-a-picture/5?i=6")
  }

  @Test func appleMusicRejectsMismatchesAndForeignLinks() throws {
    let track = try #require(Track(streamTitle: "Earth, Wind & Fire - September"))
    let data = Data(
      """
      {"resultCount": 3, "results": [
        {"artistName": "", "trackName": "September",
         "trackViewUrl": "https://music.apple.com/ch/album/x/1?i=2"},
        {"artistName": "Earth, Wind & Fire", "trackName": "September",
         "trackViewUrl": "http://music.apple.com/ch/album/x/3?i=4"},
        {"artistName": "Earth, Wind & Fire", "trackName": "September",
         "trackViewUrl": "https://example.com/ch/album/x/5?i=6"}
      ]}
      """.utf8)
    #expect(try AppleMusic.songURL(in: data, for: track) == nil)
    #expect(try AppleMusic.songURL(in: Data(#"{"results": []}"#.utf8), for: track) == nil)
  }

  @Test func appleMusicRequiresTheSameSongAndArtist() throws {
    let track = try #require(Track(streamTitle: "U2 - One"))
    func pick(_ results: String) throws -> String? {
      try AppleMusic.songURL(in: Data(#"{"results": [\#(results)]}"#.utf8), for: track)?
        .absoluteString
    }
    func song(_ artist: String, _ title: String, _ id: Int) -> String {
      #"{"artistName": "\#(artist)", "trackName": "\#(title)", "#
        + #""trackViewUrl": "https://music.apple.com/ch/album/x/1?i=\#(id)"}"#
    }
    let album = "https://music.apple.com/ch/album/x/1?i="
    #expect(try pick(song("U2", "One Tree Hill", 1)) == nil)
    #expect(try pick(song("U2 Tribute Band", "One", 1)) == nil)
    #expect(
      try pick([song("U2 Tribute Band", "One", 1), song("U2", "One", 2)].joined(separator: ","))
        == album + "2")
    #expect(
      try pick(
        [song("U2", "One (Live)", 1), song("Mary J. Blige & U2", "One", 2)].joined(separator: ","))
        == album + "2")
    #expect(
      try pick([song("Mary J. Blige & U2", "One", 1), song("U2", "One", 2)].joined(separator: ","))
        == album + "2")
    #expect(try pick(song("U2", "One - Remastered 2011", 1)) == album + "1")
  }

  @Test func appleMusicFindsNewReleasesThroughTheArtist() throws {
    let track = try #require(Track(streamTitle: "FONTAINES D.C. - Japan"))
    let artists = Data(
      """
      {"resultCount": 2, "results": [
        {"wrapperType": "artist", "artistName": "Fontaines D.C. Tribute", "artistId": 1,
         "artistLinkUrl": "https://music.apple.com/ch/artist/tribute/1?uo=4"},
        {"wrapperType": "artist", "artistName": "Fontaines D.C.", "artistId": 1341828470,
         "artistLinkUrl": "https://music.apple.com/ch/artist/fontaines-d-c/1341828470?uo=4"}
      ]}
      """.utf8)
    let artist = try #require(try AppleMusic.artist(in: artists, for: track))
    #expect(artist.id == 1_341_828_470)
    #expect(
      artist.url.absoluteString == "https://music.apple.com/ch/artist/fontaines-d-c/1341828470")

    let lookup = try #require(AppleMusic.artistSongsURL(artistID: artist.id, region: "CH"))
    let parts = try #require(URLComponents(url: lookup, resolvingAgainstBaseURL: false))
    #expect(parts.host == "itunes.apple.com")
    #expect(parts.path == "/lookup")
    #expect(parts.queryItems?.first { $0.name == "id" }?.value == "1341828470")
    #expect(parts.queryItems?.first { $0.name == "sort" }?.value == "recent")

    let songs = Data(
      """
      {"resultCount": 3, "results": [
        {"wrapperType": "artist", "artistName": "Fontaines D.C.", "artistId": 1341828470,
         "artistLinkUrl": "https://music.apple.com/ch/artist/fontaines-d-c/1341828470?uo=4"},
        {"wrapperType": "track", "artistName": "Fontaines D.C.", "trackName": "Intimate",
         "trackViewUrl": "https://music.apple.com/ch/album/intimate/6792085051?i=6792085548&uo=4"},
        {"wrapperType": "track", "artistName": "Fontaines D.C.", "trackName": "Japan",
         "trackViewUrl": "https://music.apple.com/ch/album/japan/6792085051?i=6792085543&uo=4"}
      ]}
      """.utf8)
    #expect(
      try AppleMusic.songURL(in: songs, for: track)?.absoluteString
        == "https://music.apple.com/ch/album/japan/6792085051?i=6792085543")
  }

  @Test func emptyFinalGroupClearsPreviousSong() async {
    let item = AVMutableMetadataItem()
    item.identifier = .icyMetadataStreamTitle
    item.value = "Artist - Song" as NSString
    let song = AVTimedMetadataGroup(items: [item], timeRange: .zero)
    let empty = AVTimedMetadataGroup(items: [], timeRange: .zero)
    #expect(await LiveStream.latestTrack(in: [song])?.title == "Song")
    #expect(await LiveStream.latestTrack(in: [song, empty]) == nil)
  }

  @Test func trackFollowsLivePlayback() throws {
    let stream = TestStream()
    let radio = RadioPlayer { stream }
    let first = try #require(Track(streamTitle: "  A-Team  - Médaille - Live  "))
    #expect(first.artist == "A-Team")
    #expect(first.title == "Médaille - Live")

    radio.play()
    stream.report?(.track(first))
    #expect(radio.track == nil)
    stream.report?(.playing)
    #expect(radio.track == first)
    #expect((radio.content as? RadioContent)?.programName == "A-Team — Médaille - Live")

    stream.report?(.track(Track(streamTitle: "Another artist - Next song")))
    #expect(radio.track?.title == "Next song")
    #expect((radio.content as? RadioContent)?.programName == "Another artist — Next song")
    stream.report?(.track(nil))
    #expect(radio.track == nil)
    let station = try #require(radio.content as? RadioContent)
    #expect(station.stationName == "Couleur 3")
    #expect(station.programName == nil)
    #expect(radio.state == .live)
  }

  @Test(arguments: ["", "Couleur 3", " - Song", "Artist -  "])
  func ignoresIncompleteTrackInfo(_ value: String) {
    #expect(Track(streamTitle: value) == nil)
  }

  @Test(arguments: [false, true])
  func discardsOldTrackOnDisconnect(failed: Bool) throws {
    let first = TestStream()
    let next = TestStream()
    var stream = first
    let radio = RadioPlayer { stream }
    let old = try #require(Track(streamTitle: "Artist - Previous song"))
    radio.play()
    first.report?(.playing)
    first.report?(.track(old))
    if failed {
      first.report?(.failed)
    } else {
      radio.pause()
    }
    #expect(radio.track == nil)
    #expect((radio.content as? RadioContent)?.programName == nil)

    stream = next
    radio.play()
    next.report?(.playing)
    first.report?(.track(old))
    #expect(radio.track == nil)
  }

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
