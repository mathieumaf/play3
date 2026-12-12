# Play3

Play3 is a macOS menu bar app for listening to [RTS Couleur 3](https://www.rts.ch/audio-podcast/livepopup/rts-couleur3/) live.

**Status** — The current build opens a menu bar panel and supports Quit. Live playback and system media controls are planned.

## Run locally

Open `Play3.xcodeproj` in Xcode 27.2 on macOS 27 or later. Select the **Play3** scheme and **My Mac**, then press **⌘R**. Click the radio icon in the menu bar to open the panel. Press **⌘U** to run the offline tests.

## Planned first release

Click the menu bar icon to open a small panel with the station name, playback status, **Play** or **Pause**, and **Quit**. Launching Play3 is silent. Press **Play** to tune in. After a pause, **Play** takes you straight back to the live broadcast.

Once playback starts, you should be able to close the panel and use the Mac’s media keys or Control Center to pause and resume.

The first release targets macOS 27 or later, with an English interface and a signed, notarized download through GitHub Releases.

See the [roadmap](docs/roadmap.md) for release criteria and [playback notes](docs/playback.md) for the stream and native APIs.

## License

Play3 is an independent project with no affiliation to RTS or SRG SSR. The [MIT license](LICENSE) covers the project code. Broadcasts, station branding and third-party content remain the property of their respective rights holders.
