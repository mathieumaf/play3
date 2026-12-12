# Play3

Play3 is a SwiftUI menu bar app for Couleur 3 on macOS 27+. Keep the UI and repository text in English.

## Proof

On Apple silicon with Xcode 27.2, run the same checks as CI from the repository root.

```sh
xcrun swift-format lint --strict --recursive Play3 Play3Tests
xcodebuild -project Play3.xcodeproj -scheme Play3 -destination 'platform=macOS,arch=arm64' -derivedDataPath .build test
xcodebuild -project Play3.xcodeproj -scheme Play3 -configuration Release -destination 'platform=macOS,arch=arm64' -derivedDataPath .build build
```

Expect clean lint, a passing Swift Testing run and a successful Release build. Tests use a local app host and must work offline. Build output goes into the ignored `.build` directory.

Run `open .build/Build/Products/Release/Play3.app`. Verify silent launch, a radio icon without a Dock icon, the Couleur 3 panel and **Quit Play3**. Check the actual panel after UI changes. For signing changes, inspect `codesign -d --entitlements - .build/Build/Products/Release/Play3.app`. Expect the sandbox and no debugger entitlement. Keep distribution credentials, notarization and publication out of routine checks.

## Code Review Rules

- **It launches silently.** Starting the app must leave audio and system media controls alone.
- **It stays accessible.** The menu bar item opens a panel with a working Quit action even without a Dock icon.
- **It limits privileges.** Flag weakened sandboxing, unexpected network access and debug entitlements in Release.
- **It keeps CI isolated.** PR code must run without signing secrets, write access or persisted checkout credentials.

Review the shared Xcode project and scheme. Skip local build output and per-user Xcode data.

Cite file:line for every finding, and post at most 3 nits.

## Risk

Higher tiers win on overlap.

- **High** — `.github/workflows/**`, `Play3.xcodeproj/**`, `**/*.entitlements`, dependency manifests and lockfiles, installers, release or signing scripts, `AGENTS.md`, `CLAUDE.md`, `SECURITY.md` and `docs/security/**`.
- **Low** — Documentation, UI copy and tests.
- **Medium** — Everything else, including app behavior.
