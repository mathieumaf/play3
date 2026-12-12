import AVFoundation

@MainActor
final class LiveStream: NSObject, RadioStream,
  @preconcurrency AVPlayerItemMetadataOutputPushDelegate
{
  private static let url = URL(string: "https://stream.srg-ssr.ch/srgssr/couleur3/aac/192")!
  private let player = AVPlayer()
  private var observations: [NSKeyValueObservation] = []
  private var notifications: [NSObjectProtocol] = []
  private var timeout: Task<Void, Never>?
  private var metadataLoad: Task<Void, Never>?
  private var report: (@MainActor (StreamEvent) -> Void)?

  func start(_ report: @escaping @MainActor (StreamEvent) -> Void) {
    self.report = report
    let item = AVPlayerItem(url: Self.url)
    let output = AVPlayerItemMetadataOutput(identifiers: [
      AVMetadataIdentifier.icyMetadataStreamTitle.rawValue
    ])
    output.setDelegate(self, queue: .main)
    item.add(output)
    observations = [
      item.observe(\.status) { [weak self] _, _ in
        Task { @MainActor in self?.update() }
      },
      player.observe(\.status) { [weak self] _, _ in
        Task { @MainActor in self?.update() }
      },
      player.observe(\.timeControlStatus) { [weak self] _, _ in
        Task { @MainActor in self?.update() }
      },
    ]
    // A live station has no natural end. Treat a closed stream as retryable.
    for name in [
      AVPlayerItem.didPlayToEndTimeNotification, AVPlayerItem.failedToPlayToEndTimeNotification,
    ] {
      let token = NotificationCenter.default.addObserver(
        forName: name, object: item, queue: .main
      ) { [weak self] _ in
        Task { @MainActor in self?.report?(.failed) }
      }
      notifications.append(token)
    }
    player.replaceCurrentItem(with: item)
    player.play()
    update()
  }

  func metadataOutput(
    _ output: AVPlayerItemMetadataOutput,
    didOutputTimedMetadataGroups groups: [AVTimedMetadataGroup],
    from track: AVPlayerItemTrack?
  ) {
    metadataLoad?.cancel()
    metadataLoad = Task { [weak self] in
      let track = await Self.latestTrack(in: groups)
      guard !Task.isCancelled else { return }
      self?.report?(.track(track))
    }
  }

  static func latestTrack(in groups: [AVTimedMetadataGroup]) async -> Track? {
    let latest = groups.last?.items.last
    let value = try? await latest?.load(.stringValue)
    return value.flatMap(Track.init(streamTitle:))
  }

  private func update(timedOut: Bool = false) {
    guard let item = player.currentItem else { return }
    if item.status == .failed || player.status == .failed {
      report?(.failed)
    } else if player.timeControlStatus == .playing {
      timeout?.cancel()
      timeout = nil
      report?(.playing)
    } else if timedOut {
      report?(.failed)
    } else if timeout == nil {
      report?(.buffering)
      timeout = Task { [weak self] in
        try? await Task.sleep(for: .seconds(20))
        guard !Task.isCancelled else { return }
        // Playback can recover before its observation reaches the main actor.
        self?.update(timedOut: true)
      }
    }
  }

  func stop() {
    report = nil
    metadataLoad?.cancel()
    timeout?.cancel()
    observations.removeAll()
    for token in notifications { NotificationCenter.default.removeObserver(token) }
    notifications.removeAll()
    player.pause()
    player.replaceCurrentItem(with: nil)
  }
}
