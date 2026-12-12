# Roadmap

## 1. Establish the project

- [x] Choose macOS 27+, Swift and SwiftUI, and an English-only interface.
- [x] Verify that AVPlayer can play [the direct stream](playback.md) and receive a track title.
- [ ] Create one native Xcode app target, a unit test target and a shared scheme. Start with an empty menu bar panel. Keep playback independent of the panel’s lifetime.
- [ ] Set up the public MIT repository and shipping checks once the project builds. Run the build and offline tests on pull requests. Document the manual Mac checks, configure reviews and protect the default branch.

## 2. Play Couleur 3 and control it from macOS

The first working build should pass this sequence on a Mac.

1. Launch Play3. Only the menu bar icon appears. The app stays silent and leaves other players’ media controls alone.
2. Open the panel and press **Play**. The state changes from **Connecting** to **Live** when audio starts. Closing the panel keeps the radio playing.
3. Find Couleur 3 in Control Center. Pause with the keyboard media key, then resume from Control Center. Repeat in reverse. Each command acts once, and the panel reflects the result.
4. Pause for a minute. Resume at the current broadcast. Compare with the RTS player, allowing for normal streaming latency.
5. Interrupt the connection. The panel stops claiming the station is live. Restore connectivity and retry without relaunching. Pausing during connection must prevent delayed playback.
6. Start another media app and verify Play3 respects the system’s choice of active player. Quit Play3 and confirm playback stops and its session is released.

Cover state transitions, duplicate commands and late player callbacks with offline tests. Keep live audio and system media routing in the manual checks.

## 3. Publish the first build

- Confirm the conditions for public distribution of an independent player using the [SRG SSR stream and station name](https://www.srgssr.ch/fr/conditions-dutilisations). Use original app artwork.
- Confirm the bundle identifier and Developer ID signing identity. Sign the release, [notarize it with Apple](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) and staple the ticket.
- Test a downloaded copy on a second Mac with Gatekeeper enabled. Repeat the playback checks before publishing the release on GitHub.

## 4. Add track discovery

1. Display the current artist and title when the stream supplies reliable metadata. Check a full song transition and a spoken segment. Clear stale data on pause, error or reconnect and fall back to the station name.
2. Offer **Search in Apple Music** on a track. Send the query only on click. Start with an encoded search for artist and title. Consider direct song links once matching is reliable.
