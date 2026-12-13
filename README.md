# Play3

Play3 brings [RTS Couleur 3](https://www.rts.ch/audio-podcast/livepopup/rts-couleur3/) live to the macOS menu bar.

**Status** — Build from source on macOS 27 or later. There is no published binary yet.

## Run locally

Open `Play3.xcodeproj` in Xcode 27.2 on macOS 27 or later. Select the **Play3** scheme and **My Mac**, then press **⌘R**. Click the radio icon in the menu bar to open the panel. Press **⌘U** to run the offline tests.

## Listen live

Click the menu bar icon to open a small panel with the station name, playback status, **Play** or **Pause**, and **Quit**. Launching Play3 is silent. Press **Play** to tune in. After a pause, **Play** takes you straight back to the live broadcast.

Close the panel and the radio keeps playing. Use the Mac’s play/pause key when Play3 is the active player. If you have several players open, select **Couleur 3** in Control Center to control Play3 directly. A browser with its own media shortcuts can also respond to the global key.

When Couleur 3 sends an artist and title, Play3 shows them in the panel and Control Center. Hover over a long track name in the panel to see the full text. Track information comes directly from the broadcast and can lag behind the audio.

Click the track or **Open in Apple Music** to open the song in the Music app. Play3 looks up the artist and title in the Apple Music catalog only when you click and never starts playback in Music. The radio keeps playing while you browse. If the song isn’t in the catalog, Play3 opens the artist instead, or says so when the artist is missing too.

If the stream disconnects or stays stuck connecting for 20 seconds, click **Retry**. You can also pause while connecting to cancel the attempt.

Play3 connects directly to the broadcaster when you press Play. It has no account, analytics or listening history.

See the [roadmap](docs/roadmap.md) for release criteria and [playback notes](docs/playback.md) for the stream and native APIs.

## License

Play3 is an independent project with no affiliation to RTS or SRG SSR. The [MIT license](LICENSE) covers the project code. Broadcasts, station branding and third-party content remain the property of their respective rights holders.
