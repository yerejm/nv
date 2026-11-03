# 17 — Trace a preference through the application

Trace a concrete global setting from its control to defaults and a live editor update, then compare database settings.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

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

Then compare storage format. Its owner is `NotationPrefs`, archived in the database, and its delegate can reconfigure monitoring or flush persistence. The settings controller stages encryption/format confirmations and uses [InvocationRecorder](../../Sources/Application/InvocationRecorder.m) when a later sheet must run after a change completes. Body font bridges the global and collection scopes, so scope cannot always be inferred from a pane label alone.

## Checkpoint

For a new preference, name its persistence owner, setter, observers and UI control. Explain why the same setter's sender argument changes propagation.

**Expected explanation:** The global right-to-left setting is stored by GlobalPrefs, whose setter dispatches its selector name to registered observers. LinkingEditor rereads the value and applies it. The sender is excluded; using GlobalPrefs itself as sender suppresses that callback path. A storage-format preference instead belongs to NotationPrefs and can change monitoring and persistence through its delegate, so copying the global-setting recipe would omit necessary work.

**Read alongside:** [CallbackTests](../../Tests/Application/CallbackTests.m) and [PreferencesIsolationTests](../../Tests/Preferences/PreferencesIsolationTests.m).

---

[Previous: 16](16-external-editors.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 18](18-layout-and-activation.md)
