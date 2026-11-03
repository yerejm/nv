# 03 — Follow launch into an active collection

Follow folder resolution, collection construction and deferred events into the first usable notes collection.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 02](02-appkit-composition.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 04](04-state-and-identity.md)

## Source route

**Read in order:** `applicationDidFinishLaunching:`, `_mountVolumeForAliasData:`, `setNotationController:` and `runDelayedUIActionsAfterLaunch` in [AppController.m](../../Sources/Application/AppController.m); then `init`, `initWithDirectoryRef:error:` and `_readAndInitializeSerializedNotes` in [NotationController.m](../../Sources/Notes/Storage/NotationController.m).

## How the code works

At launch, the app resolves the remembered folder bookmark or the default notes directory. Option changes the entry path to folder selection. A missing volume can trigger asynchronous mount resolution behind a modal panel. Failure to construct the collection leads to a folder-choice/quit loop.

The collection initializes containers, reads the snapshot, installs database preferences, restores note delegates, initializes journaling, configures individual-file monitoring if needed and performs compatible migrations. For this first pass, treat snapshot decoding and journal recovery as named operations; [chapters 10](10-automatic-saving-and-snapshots.md)–[13](13-compatibility-and-encryption.md) unpack them.

`setNotationController:` closes the previous collection's resources, installs the table and tag sources, sets the UI delegate, connects bookmark resolution, restores selection/query state, clears old window undo actions and saves the directory bookmark. Deferred file opens and note URLs are then handled against a real collection. Later UI setup completes appearance, menus, Services and activation shortcuts.

## Checkpoint

The UI can exist before the notes are available. Identify where a URL arriving during launch is retained and where it is finally interpreted.

**Expected explanation:** Early URL delivery and ready-to-use note storage are separate events. The application retains early URLs, installs a NotationController and then dispatches those requests. Follow the deferred requests through setNotationController: and the launch callbacks rather than treating applicationDidFinishLaunching: as a single uninterrupted construction step.

**Read alongside:** `testOpenURLsBeforeLaunchAreKeptForLaunch` in [NativeLinkRoutingTests](../../Tests/Application/NativeLinkRoutingTests.m).

---

[Previous: 02](02-appkit-composition.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 04](04-state-and-identity.md)
