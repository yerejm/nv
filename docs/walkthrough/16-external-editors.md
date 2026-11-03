# 16 — Cross the external editor boundary

Compare direct-file editing with ODB sessions, including their save, close and temporary-space lifetimes.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 15](15-capture-and-export.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 17](17-preferences-and-callbacks.md)

## Source route

**Read in order:** `editNoteExternally:` in [AppController.m](../../Sources/Application/AppController.m); `canEditNoteDirectly:` and `canEditAllNotes:` in [ExternalEditorListController.m](../../Sources/Integrations/ExternalEditorListController.m); `editNote:inEditor:context:`, `_editFile:inEditor:options:forClient:context:` and Apple-event handlers in [ODBEditor.m](../../Vendor/ODBEditor/ODBEditor.m); [TemporaryFileCachePreparer.m](../../Sources/Integrations/TemporaryFileCachePreparer.m); `odbEditor:didModifyFile:newFileLocation:context:` and `odbEditor:didClosefile:context:` in [NoteObject.m](../../Sources/Notes/Model/NoteObject.m).

## How the code works

First branch on direct-file eligibility. That path opens the backing file and relies on [chapter 14's monitoring](14-external-file-reconciliation.md). Otherwise the editor must support ODB. NV prepares a temporary space, writes UTF-8 text, records the note client/context by path and sends the launch Apple event. Save and close events look up that session rather than creating a replacement note.

```mermaid
flowchart TD
    Start["Edit note externally"] --> Direct{"Direct-file editing?"}
    Direct -->|Yes| Open["Open backing file"]
    Open --> Scan["External save triggers<br/>folder reconciliation"]
    Scan --> Reconcile["Update the existing note,<br/>or keep its pending local edit"]

    Direct -->|No| Eligible{"ODB support and<br/>size check pass?"}
    Eligible -->|No| Refuse["Refuse edit"]
    Eligible -->|Yes| Protected{"Protected space?"}
    Protected -->|Yes| RAM["Prepare RAM disk"]
    Protected -->|No| Temp["Prepare private folder"]
    RAM -->|Success| Session["Write UTF-8 copy,<br/>register session and launch"]
    Temp -->|Success| Session
    RAM -.->|Failure| Refuse
    Temp -.->|Failure| Refuse

    Session -->|Save event| Update["Import body into same note,<br/>refresh UI and schedule saving"]
    Session -->|Close event| Cleanup["Delete temporary file<br/>and remove session"]
    Session -->|Launch error| Cleanup
    Cleanup --> Release["Release editing space<br/>when no sessions remain"]
```

Save and close are independent events: saving does not end the ODB session. The protected branch applies to encrypted single-database storage unless the hidden insecure override is enabled; preparation failure does not fall back to an ordinary folder. The diagram shows the ordinary save/close path. Deletion, collection replacement and termination also cancel sessions or release their space, and the editor's own autosave copies remain outside NV's control.

For an encrypted database in normal settings, follow the asynchronous RAM-disk preparation and main-queue completion. The serial queue prevents overlapping mount/detach operations. A release during preparation abandons old callbacks. Check the 8 MiB note limit, failure alerts and hidden insecure override before describing protection guarantees.

A save imports the temporary body into the same note and schedules normal persistence. A close removes the file and, after the last session, releases the space. Collection closure/deletion must cancel clients before their non-retained callback references become invalid. Editor-owned autosaves are not managed here.

## Checkpoint

Explain why direct file editing and ODB editing have different return paths, and which event ends each temporary resource's lifetime.

**Expected explanation:** Direct editing returns through folder reconciliation and has no ODB temporary-file lifetime. ODB editing returns through a registered note client and preserves that note's UUID. An ODB save imports content but leaves the session open; a close deletes its temporary file and removes its session. Only after the last session is removed can the shared editing space be released. A request to launch an editor is not proof that it opened successfully.

**Read alongside:** [EditingSpaceTests](../../Tests/Integrations/EditingSpaceTests.m) and `testODBSaveAndCloseCallbacksPreserveLocalNoteIdentity` in [NativeStorageTests](../../Tests/Notes/Storage/NativeStorageTests.m). [AcceptanceEditorSession](../../Tests/Support/AcceptanceEditorSession.m) is test infrastructure for owning an editor process, not production integration code.

---

[Previous: 15](15-capture-and-export.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 17](17-preferences-and-callbacks.md)
