# Play3 threat model

## Current scope

A Mac user launches a locally built, ad hoc signed application. [Play3App](../../Play3/Play3App.swift) shows static text in a menu bar panel and accepts a local Quit action. There is no backend, account, stored listening history or network input. The public source repository is the only current distribution channel.

## Trust boundaries

- **Mac user and app.** Protect the user’s files, privacy and control of audio. The [sandbox](../../Play3/Play3.entitlements) grants no network, microphone or extra file access. The [Xcode project](../../Play3.xcodeproj/project.pbxproj) enables hardened runtime and excludes debugger access in Release.
- **Contributor and CI.** Treat PR sources, Xcode build phases and tests as untrusted code. The [check job](../../.github/workflows/ci.yml) runs on a GitHub-hosted Mac with read-only repository access. It must never receive release credentials or publish artifacts. Review changes to the workflow and shared scheme before merging.
- **Maintainer and users.** Protect repository integrity and future signing identities. A passing build provides no proof of Developer ID signing or notarization.

## Planned changes

Revisit this model when adding streaming, external links or public binaries. The planned broadcaster connection exposes the listener’s IP to the service. Treat metadata as untrusted text and open external searches only on a user action. The release signer, key storage and publication workflow remain undecided.
