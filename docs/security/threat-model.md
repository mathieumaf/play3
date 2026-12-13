# Play3 threat model

## Current scope

A Mac user launches a locally built, ad hoc signed application. [Play3App](../../Play3/Play3App.swift) accepts menu bar actions. Once the user starts listening, [RadioPlayer](../../Play3/RadioPlayer.swift) also accepts media commands from macOS. There is no Play3 backend, account or stored listening history. The public source repository is the only current distribution channel.

## Trust boundaries

- **Mac user and app.** Protect the user’s files, privacy and control of audio. The [sandbox](../../Play3/Play3.entitlements) allows outbound connections. It grants no inbound server, microphone or extra file access. The [Xcode project](../../Play3.xcodeproj/project.pbxproj) enables hardened runtime and excludes debugger access in Release.
- **App and broadcaster.** [LiveStream](../../Play3/LiveStream.swift) passes a fixed HTTPS URL to AVFoundation. The network entitlement permits other destinations too. Keep the stream address independent of untrusted media and metadata. The broadcaster and its delivery providers receive the listener’s IP address. Pause detaches the item and discards its callbacks.
- **Broadcast metadata.** Treat artist and title as untrusted text. Play3 displays them in the panel and shares them with macOS Now Playing, where they may be visible on system surfaces. Play3 keeps no track history.
- **Apple Music lookup.** When the user clicks the track, [AppleMusic](../../Play3/AppleMusic.swift) sends the artist and title as one query value to the fixed HTTPS host `itunes.apple.com` through an ephemeral session, along with the Mac’s region. When the song search misses, it also searches for the artist and looks up that artist’s recent songs on the same host. Apple receives the query and the listener’s IP address. Play3 treats the response as untrusted, opens only an HTTPS `music.apple.com` link without credentials, port or tracking parameters, and hands it to Music by bundle identifier. Music may retain the song or artist it shows.
- **Contributor and CI.** Treat PR sources, Xcode build phases and tests as untrusted code. The [check job](../../.github/workflows/ci.yml) runs on a GitHub-hosted Mac with read-only repository access. It must never receive release credentials or publish artifacts. Review changes to the workflow and shared scheme before merging.
- **Maintainer and users.** Protect repository integrity and future signing identities. A passing build provides no proof of Developer ID signing or notarization.

## Planned changes

Revisit this model before distributing public binaries. The release signer, key storage and publication workflow remain undecided.
