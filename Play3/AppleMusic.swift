import Foundation

/// Finds a Couleur 3 track in the Apple Music catalog so the Music app can open it directly.
///
/// Music ignores the query in search links, so Play3 resolves a song link first.
enum AppleMusic {
  static let bundleIdentifier = "com.apple.Music"

  private struct Response: Decodable {
    let results: [Item]
  }

  /// A song or artist from the iTunes Search API. Lookups mix both kinds in one list.
  private struct Item: Decodable {
    let artistId: Int?
    let artistName: String?
    let artistLinkUrl: URL?
    let trackName: String?
    let trackViewUrl: URL?
  }

  /// Builds a song search for the artist and title.
  static func lookupURL(for track: Track, region: String?) -> URL? {
    apiURL(
      path: "/search",
      [
        URLQueryItem(name: "term", value: "\(track.artist) \(track.title)"),
        URLQueryItem(name: "media", value: "music"),
        URLQueryItem(name: "entity", value: "song"),
        URLQueryItem(name: "limit", value: "10"),
      ], region: region)
  }

  /// Builds an artist search. The song index can lag behind new releases.
  static func artistSearchURL(for track: Track, region: String?) -> URL? {
    apiURL(
      path: "/search",
      [
        URLQueryItem(name: "term", value: track.artist),
        URLQueryItem(name: "media", value: "music"),
        URLQueryItem(name: "entity", value: "musicArtist"),
        URLQueryItem(name: "limit", value: "5"),
      ], region: region)
  }

  /// Builds a lookup of the artist's most recent songs, which includes new releases.
  static func artistSongsURL(artistID: Int, region: String?) -> URL? {
    apiURL(
      path: "/lookup",
      [
        URLQueryItem(name: "id", value: String(artistID)),
        URLQueryItem(name: "entity", value: "song"),
        URLQueryItem(name: "limit", value: "200"),
        URLQueryItem(name: "sort", value: "recent"),
      ], region: region)
  }

  /// Picks the best song for the track, ignoring case and accents.
  ///
  /// An exact title beats a version such as "Title (Live)" or "Title - 2018 Remaster", and the
  /// same artist beats a shared credit. Any other title or artist never matches.
  static func songURL(in data: Data, for track: Track) throws -> URL? {
    let title = normalized(track.title)
    let artist = normalized(track.artist)
    var best: (rank: Int, url: URL)?
    for item in try decode(data) {
      guard
        let name = item.artistName, let artistRank = artistRank(normalized(name), artist),
        let trackName = item.trackName, let titleRank = titleRank(normalized(trackName), title),
        let link = item.trackViewUrl, let url = musicURL(link)
      else { continue }
      let rank = titleRank * 2 + artistRank
      if rank < best?.rank ?? .max { best = (rank, url) }
    }
    return best?.url
  }

  /// Picks the artist whose name equals the track's artist, ignoring case and accents.
  static func artist(in data: Data, for track: Track) throws -> (id: Int, url: URL)? {
    let artist = normalized(track.artist)
    for item in try decode(data) {
      guard
        item.trackName == nil, let id = item.artistId, let name = item.artistName,
        normalized(name) == artist, let link = item.artistLinkUrl, let url = musicURL(link)
      else { continue }
      return (id, url)
    }
    return nil
  }

  /// Looks up the track when the user asks for it.
  ///
  /// Returns the song, or the artist page when only the artist is in the catalog.
  static func destination(for track: Track) async throws -> URL? {
    let region = Locale.current.region?.identifier
    let session = URLSession(configuration: .ephemeral)
    defer { session.finishTasksAndInvalidate() }

    if let song = try songURL(
      in: await fetch(lookupURL(for: track, region: region), session), for: track)
    {
      return song
    }
    guard
      let artist = try artist(
        in: await fetch(artistSearchURL(for: track, region: region), session), for: track)
    else { return nil }
    let songs = try await fetch(artistSongsURL(artistID: artist.id, region: region), session)
    return try songURL(in: songs, for: track) ?? artist.url
  }

  private static func fetch(_ url: URL?, _ session: URLSession) async throws -> Data {
    guard let url else { throw URLError(.badURL) }
    let (data, response) = try await session.data(
      for: URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10))
    guard (response as? HTTPURLResponse)?.statusCode == 200 else {
      throw URLError(.badServerResponse)
    }
    return data
  }

  private static func decode(_ data: Data) throws -> [Item] {
    try JSONDecoder().decode(Response.self, from: data).results
  }

  private static func apiURL(path: String, _ items: [URLQueryItem], region: String?) -> URL? {
    var parts = URLComponents()
    parts.scheme = "https"
    parts.host = "itunes.apple.com"
    parts.path = path
    var items = items
    if let region, region.count == 2, region.allSatisfy(\.isASCII) {
      items.append(URLQueryItem(name: "country", value: region))
    }
    parts.queryItems = items
    // A literal plus sign in the query would otherwise read as a space.
    parts.percentEncodedQuery = parts.percentEncodedQuery?.replacingOccurrences(
      of: "+", with: "%2B")
    return parts.url
  }

  /// Ranks the same artist first, then a catalog credit that lists the artist by name.
  ///
  /// Only the catalog credit is split, because band names such as Earth, Wind & Fire contain
  /// the same separators.
  private static func artistRank(_ credit: String, _ artist: String) -> Int? {
    if credit == artist { return 0 }
    let separators = [", ", " & ", " feat. ", " ft. ", " featuring ", " x ", " with "]
    var names = [credit]
    for separator in separators {
      names = names.flatMap { $0.components(separatedBy: separator) }
    }
    return names.contains(artist) ? 1 : nil
  }

  /// Ranks the exact title first, then a version that adds a bracketed or dashed suffix.
  private static func titleRank(_ name: String, _ title: String) -> Int? {
    if name == title { return 0 }
    let isVersion = { (long: String, short: String) in
      [" (", " [", " - "].contains { long.hasPrefix(short + $0) }
    }
    return isVersion(name, title) || isVersion(title, name) ? 1 : nil
  }

  /// Accepts only HTTPS links on music.apple.com and drops tracking parameters.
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
