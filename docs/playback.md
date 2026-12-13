# Playback notes

## Stream

Use the HTTPS version of the Couleur 3 AAC 192 kb/s address in the [SRG SSR internet radio directory, page 5](https://www.broadcast.ch/fileadmin/kundendaten/Dokumente/Internet_Streaming/links_for_streaming_internetradio_de_fr_it.pdf#page=5).

```text
https://stream.srg-ssr.ch/srgssr/couleur3/aac/192
```

Connect directly from the Mac. The player needs no embedded browser, HTML parser, account or relay server. Keep the directory address in one place so it can be updated if the broadcaster changes it.

## What was tested

On 12 December 2026, a short, muted [AVPlayer](https://developer.apple.com/documentation/avfoundation/avplayer) probe on macOS 27.2.1 reached the playing state after about three seconds. Its playback clock advanced for seven seconds. An `AVPlayerItemMetadataOutput` delegate received an `icy/StreamTitle` value containing an artist and song title. A separate probe identified stereo AAC at 48 kHz and about 192 kb/s.

To inspect the live stream without playing sound, run this optional diagnostic with FFmpeg installed.

```sh
ffprobe -v error -rw_timeout 7000000 -analyzeduration 1500000 -probesize 64000 \
  -show_entries stream=codec_name,sample_rate,channels,bit_rate:format_tags=icy-name,StreamTitle \
  -of json 'https://stream.srg-ssr.ch/srgssr/couleur3/aac/192'
```

## Track display

[LiveStream](../Play3/LiveStream.swift) reads timed ICY `StreamTitle` metadata from the playing item. [Track](../Play3/Track.swift) splits the text at the first spaced hyphen in `Artist - Title` and trims both fields. A blank or incomplete update clears the previous track. Play3 cannot detect the start of speech if the broadcaster keeps sending the previous title or sends no update.

The panel shows the title above the artist. Control Center keeps the station name and uses the radio program field for the artist and title. Both surfaces hide the track while buffering and discard it on pause, error or a new connection.

To check **Open in Apple Music**, click the track in the panel with Music installed. Verify that Music shows the album with the song while the radio keeps playing and Music stays stopped. [AppleMusic](../Play3/AppleMusic.swift) resolves the song first with the public [iTunes Search API](https://performance-partners.apple.com/search-api) because Music 1.7 ignores the query in `music.apple.com/search` links, whether they arrive as HTTPS or `music://` URLs. It ignores case and accents, and requires the broadcast title, either exactly or with a bracketed or dashed version suffix such as `(Live)` or `- 2011 Remaster`. The artist must be the same or appear by name in a catalog credit such as `Fontaines D.C. & ROSALÍA`, so tribute bands and longer titles never match. An exact title wins over a version, then the same artist wins over a shared credit. Play3 opens the winner’s `music.apple.com` song link with Music. The search index can lag behind new releases, so Play3 then looks up the artist by exact name and checks their 200 most recent songs. If the song is still missing, Music opens the artist page.

## Native integration

The app owns a [RadioPlayer](../Play3/RadioPlayer.swift) independently of the [MenuBarExtra](https://developer.apple.com/documentation/swiftui/menubarextra) panel. The first press of **Play** creates a local [Now Playing session](https://developer.apple.com/documentation/nowplaying/publishing-media-sessions) using live radio content. The panel and macOS share the same play, pause and toggle actions. macOS chooses which player receives global media keys.

Each connection gets a new [LiveStream](../Play3/LiveStream.swift). The player reports **Live** when AVPlayer enters the playing state. During a stall, it returns to **Connecting**. A failed or ended stream, or 20 seconds of continuous buffering, releases the connection and offers **Retry**. Pause cancels the pending connection or drops the playing item. Resume always opens the live URL again.

Run the [on-device checks](roadmap.md) for changes to media routing. The offline tests use simulated stream events and never contact the broadcaster.
