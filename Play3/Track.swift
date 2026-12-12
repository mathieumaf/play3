import Foundation

struct Track: Equatable {
  let artist: String
  let title: String

  var appleMusicSearchURL: URL? {
    guard
      let term = "\(artist) \(title)".addingPercentEncoding(withAllowedCharacters: .alphanumerics)
    else { return nil }
    return URL(string: "https://music.apple.com/search?term=\(term)")
  }

  init?(streamTitle: String) {
    guard let separator = streamTitle.range(of: " - ") else { return nil }
    let artist = streamTitle[..<separator.lowerBound].trimmingCharacters(
      in: .whitespacesAndNewlines)
    let title = streamTitle[separator.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
    guard !artist.isEmpty, !title.isEmpty else { return nil }
    self.artist = artist
    self.title = title
  }
}
