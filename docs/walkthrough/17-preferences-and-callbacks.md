# 17 — Trace a preference through the application

Trace a concrete global setting from its control to defaults and a live editor update, then compare database settings.

Source baseline: the commit `improve Fonts panel contrast and section headings`. Last checked against source: 2026-12-17. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 16](16-external-editors.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 18](18-layout-and-activation.md)

## Source route

**Read in order:** `init`, `registerWithTarget:forChangesInSettings:`, `notifyCallbacksForSelector:excludingSender:` and one setter in [GlobalPrefs.m](../../Sources/Application/GlobalPrefs.m); the corresponding control in [Preferences.xib](../../Resources/Base.lproj/Preferences.xib) and action in [PrefsWindowController.m](../../Sources/Preferences/PrefsWindowController.m); the target's `settingChangedForSelectorString:`; then [NotationPrefsViewController.m](../../Sources/Preferences/NotationPrefsViewController.m).

## How the code works

The right-to-left editing control invokes `changedWritingDirection:` in `PrefsWindowController`. Its action calls `setRightToLeftEditing:sender:` with the settings controller as sender. The setter stores the boolean in defaults and dispatches its selector string to registered observers. In [LinkingEditor.m](../../Sources/Editor/LinkingEditor.m), `settingChangedForSelectorString:` recognizes that selector and calls `updateWritingDirection`.

```mermaid
sequenceDiagram
    actor User
    participant UI as PrefsWindowController
    participant Prefs as GlobalPrefs
    participant Defaults as NSUserDefaults
    participant Editor as LinkingEditor

    Note over Prefs,Editor: At initialization, the editor registers for the setter selector
    User->>UI: Toggle right-to-left editing
    UI->>Prefs: setRightToLeftEditing:sender:<br/>value and settings controller
    Prefs->>Defaults: Store RightToLeftEditing boolean
    Prefs->>Prefs: SEND_CALLBACKS using the setter selector
    Note over Prefs: Exclude original sender<br/>Prefs-as-sender suppresses callbacks
    Prefs->>Editor: settingChangedForSelectorString:
    Editor->>Prefs: Read rightToLeftEditing
    Prefs-->>Editor: Current value
    Editor->>Editor: updateWritingDirection<br/>Preserve selected range
```

The callback identifies the changed setting; it does not carry a replacement value. The editor rereads the preference, applies the writing direction to the body and restores the selected range. These callbacks run directly in the setter's call path. Per-database preferences use a separate owner and delegate path, described below.

Then compare storage format. Its owner is `NotationPrefs`, archived in the database, and its delegate can reconfigure monitoring or flush persistence. The settings controller stages encryption/format confirmations and uses [InvocationRecorder](../../Sources/Application/InvocationRecorder.m) when a later sheet must run after a change completes.

## Body font

Follow **Set…** in the Fonts & Colors pane to `changeBodyFont:` in [PrefsWindowController.m](../../Sources/Preferences/PrefsWindowController.m). Before showing the shared panel, the controller looks for a source-list outline with a scroll view. The inset list style lets AppKit highlight the selected family and lets the controller set the group labels. On opening, scrolling or a list frame change, `refreshFontFamilyHeadings:` schedules a main-queue pass after AppKit prepares the rows. It gives group headings a bold font two points above the system size and the dynamic text color. AppKit still draws the family names and samples.

The panel sends `changeFont:` through the responder chain. The controller rejects bold and italic defaults to preserve note styles. An accepted font goes to `GlobalPrefs` through `setNoteBodyFont:sender:`. [AppController](../../Sources/Application/AppController.m) calls `restyleAllNotes` in [NotationController](../../Sources/Notes/Storage/NotationController.m), which uses the collection's prior base font before recording the new one. The settings controller refreshes its own preview because it was the sender.

## Checkpoint

For a new preference, name its persistence owner, setter, observers and UI control. Explain why the same setter's sender argument changes propagation.

**Expected explanation:** The global right-to-left setting is stored by GlobalPrefs, whose setter dispatches its selector name to registered observers. LinkingEditor rereads the value and applies it. The sender is excluded; using GlobalPrefs itself as sender suppresses that callback path. A storage-format preference instead belongs to NotationPrefs and can change monitoring and persistence through its delegate, so copying the global-setting recipe would omit necessary work.

**Read alongside:** [CallbackTests](../../Tests/Application/CallbackTests.m), [PreferencesIsolationTests](../../Tests/Preferences/PreferencesIsolationTests.m) and `CheckBodyFontPanel` in [IsolatedLaunch.m](../../Tests/Tools/IsolatedLaunch.m).

---

[Previous: 16](16-external-editors.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 18](18-layout-and-activation.md)
