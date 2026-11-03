# 01 — Establish the executable and build inputs

Connect the executable, Xcode source list and resource declarations before tracing application events.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Walkthrough index](../code-walkthrough.md) · [Next: 02](02-appkit-composition.md)

## Source route

**Read in order:** [README](../../README.md), [Makefile](../../Makefile), the `PBXSourcesBuildPhase` and build settings in [project.pbxproj](../../Notation.xcodeproj/project.pbxproj), [Info.plist](../../Configuration/Info.plist), [Notation_Prefix.pch](../../Configuration/Notation_Prefix.pch).

## How the code works

Start by identifying the product: the `Notation` scheme builds a native macOS application named Notational Velocity. Development and Deployment outputs are copied to the same convenient app location. The Makefile serializes these targets. The source list is explicit; files on disk are not automatically compiled.

In Info.plist, locate `NSMainNibFile`, `NSPrincipalClass`, `CFBundleURLTypes`, `NSServices` and `OSAScriptingDefinition`. These entries explain how launches, file opens, note URLs, Services and AppleScript can enter the app. The prefix header explains globally available helpers such as `NVLoadNib`, `NVArchiveObject`, `NVLogStorage` and `NVFileReference`.

## Checkpoint

Identify the compiled entry point, the UI composition resource and the source membership list as three different things. ARC is enabled, but manually allocated C buffers and Core Foundation values still have explicit ownership rules.

**Expected explanation:** The compiled entry point is main.m; it enters NSApplicationMain. Info.plist names MainMenu, whose nib supplies the initial object graph. The Xcode build phase determines which source files become part of the executable. Adding a file to a directory alone changes neither that graph nor the compiled source list.

---

[Walkthrough index](../code-walkthrough.md) · [Next: 02](02-appkit-composition.md)
