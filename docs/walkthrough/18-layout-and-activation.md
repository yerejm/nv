# 18 — Explain window layout and desktop activation

Connect window geometry, responder focus, desktop presence and asynchronous activation.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 17](17-preferences-and-callbacks.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 19](19-switching-and-shutdown.md)

## Source route

**Read in order:** `switchViewLayout:`, layout save/restore helpers, full-screen callbacks, `toggleCollapse:`, `updateDesktopPresence`, `statusItemAction:`, `toggleNVActivation:` and `bringFocusToControlField:` in [AppController.m](../../Sources/Application/AppController.m); [NVSplitView.m](../../Sources/Application/NVSplitView.m); `updateTextWidth` in [LinkingEditor.m](../../Sources/Editor/LinkingEditor.m); [NVHotKey.m](../../Sources/Application/NVHotKey.m) and [NVShortcutRecorder.m](../../Sources/Preferences/NVShortcutRecorder.m).

## How the code works

Layout involves both stored geometry and transient focus/visibility. The split view remembers the expanded leading-pane size, while the app coordinates toolbar visibility and editing focus. `horizontalLayout` denotes side-by-side panes. Full screen can temporarily change layout, records that fact in defaults and restores it on exit or next launch.

Appearance changes reset derived attributes; table cells, tag images, editor colors and scroll views then need refreshed values. Read [UnifiedCell](../../Sources/NoteList/UnifiedCell.m), [NoteAttributeColumn](../../Sources/NoteList/NoteAttributeColumn.m), [HeaderViewWithMenu](../../Sources/NoteList/HeaderViewWithMenu.m) and [AugmentedScrollView](../../Sources/NoteList/AugmentedScrollView.m) for the drawing responsibilities.

Activation requires bringing the app forward, ordering the window and establishing search focus at the right time. Dock/menu-bar preferences preserve at least one access point. Shortcut recording temporarily suspends the app's existing global shortcut, then validates/restores registration.

## Checkpoint

Distinguish making a window visible, making the app active and giving a particular control keyboard focus. Explain why an acceptance test can observe those states at different moments.

**Expected explanation:** A visible window can belong to an inactive app, and an active app can have focus somewhere other than the search field. Activation behavior therefore needs to establish all three states. Layout adds another dimension: collapsing the list hides search controls and focuses the editor without changing the note's identity. Stored pane geometry and temporary full-screen layout changes must be read separately.

**Read alongside:** [NativeActivationTests](../../Tests/Application/NativeActivationTests.m), [ShortcutRecorderTests](../../Tests/Preferences/ShortcutRecorderTests.m), [LocalizedLayoutTests](../../Tests/Resources/LocalizedLayoutTests.m) and layout/activation checks in [IsolatedLaunch.m](../../Tests/Tools/IsolatedLaunch.m).

---

[Previous: 17](17-preferences-and-callbacks.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 19](19-switching-and-shutdown.md)
