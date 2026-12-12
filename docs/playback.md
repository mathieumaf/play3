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

The title is free text. One sample cannot establish how reliably it tracks song changes or what appears during speech.

## Native integration

- Use SwiftUI’s [MenuBarExtra](https://developer.apple.com/documentation/swiftui/menubarextra) with the window style for the panel. Keep the player and media session alive at app scope.
- Route panel and system commands through the same playback model. On pause, detach the current item. On resume, create a new item at the live edge. Ignore callbacks from discarded items.
- Use a local [Now Playing](https://developer.apple.com/documentation/nowplaying) session with [RadioContent](https://developer.apple.com/documentation/nowplaying/radiocontent) and live duration. Expose play, pause and toggle. Omit seeking and track navigation.

A small Swift 6 sample using these menu and session types passed type checking with Xcode 27.2 targeting macOS 27.0. Audible output, media key routing and Control Center behavior still need the [on-device checks](roadmap.md).
