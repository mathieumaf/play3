import Foundation

struct Track: Equatable {
  let artist: String
  let title: String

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
