import Foundation

/// Finds a Couleur 3 track in the Apple Music catalog so the Music app can open it directly.
///
/// Music ignores the query in search links, so Play3 resolves a song link first.
enum AppleMusic {
  static let bundleIdentifier = "com.apple.Music"

  private struct Response: Decodable {
    let results: [Song]
  }

  private struct Song: Decodable {
    let artistName: String
    let trackName: String
    let trackViewUrl: URL
  }

  /// Builds a request to the public iTunes Search API for the artist and title.
  static func lookupURL(for track: Track, region: String?) -> URL? {
    var parts = URLComponents()
    parts.scheme = "https"
    parts.host = "itunes.apple.com"
    parts.path = "/search"
    var items = [
      URLQueryItem(name: "term", value: "\(track.artist) \(track.title)"),
      URLQueryItem(name: "media", value: "music"),
      URLQueryItem(name: "entity", value: "song"),
      URLQueryItem(name: "limit", value: "10"),
    ]
    if let region, region.count == 2, region.allSatisfy(\.isASCII) {
      items.append(URLQueryItem(name: "country", value: region))
    }
    parts.queryItems = items
    // A literal plus sign in the query would otherwise read as a space.
    parts.percentEncodedQuery = parts.percentEncodedQuery?.replacingOccurrences(
      of: "+", with: "%2B")
    return parts.url
  }

  /// Picks the first song whose artist and title match the track, ignoring case and accents.
  static func songURL(in data: Data, for track: Track) throws -> URL? {
    let songs = try JSONDecoder().decode(Response.self, from: data).results
    let artist = normalized(track.artist)
    let title = normalized(track.title)
    let candidates = songs.compactMap { song -> (title: String, url: URL)? in
      let songArtist = normalized(song.artistName)
      guard
        !songArtist.isEmpty, songArtist.contains(artist) || artist.contains(songArtist),
        let url = musicURL(song.trackViewUrl)
      else { return nil }
      return (normalized(song.trackName), url)
    }
    let match =
      candidates.first { $0.title == title } ?? candidates.first { $0.title.hasPrefix(title) }
    return match?.url
  }

  /// Looks up the track when the user asks for it.
  static func songURL(for track: Track) async throws -> URL? {
    guard let url = lookupURL(for: track, region: Locale.current.region?.identifier) else {
      return nil
    }
    let session = URLSession(configuration: .ephemeral)
    defer { session.finishTasksAndInvalidate() }
    let (data, response) = try await session.data(
      for: URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10))
    guard (response as? HTTPURLResponse)?.statusCode == 200 else {
      throw URLError(.badServerResponse)
    }
    return try songURL(in: data, for: track)
  }

  /// Accepts only HTTPS song links on music.apple.com and drops tracking parameters.
  private static func musicURL(_ url: URL) -> URL? {
    guard
      var parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
      parts.scheme == "https",
      parts.host == "music.apple.com",
      parts.user == nil, parts.password == nil, parts.port == nil
    else { return nil }
    parts.queryItems = parts.queryItems?.filter { $0.name == "i" }
    if parts.queryItems?.isEmpty == true { parts.queryItems = nil }
    parts.fragment = nil
    return parts.url
  }

  private static func normalized(_ text: String) -> String {
    text.folding(
      options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil
    )
    .trimmingCharacters(in: .whitespacesAndNewlines)
  }
}
