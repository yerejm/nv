# 09 — Add tags bookmarks and deletion

Connect tags and bookmarks to identity, then follow deletion through its dependent resources.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 08](08-editor-text-system.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 10](10-automatic-saving-and-snapshots.md)

## Source route

**Read in order:** `tagNote:` and `applySharedTags:toNotes:originalSharedTags:` in [AppController.m](../../Sources/Application/AppController.m); `updateLabelConnections` in [NoteObject.m](../../Sources/Notes/Model/NoteObject.m); [LabelObject.m](../../Sources/Notes/Model/LabelObject.m) and [LabelsListController.m](../../Sources/NoteList/LabelsListController.m); `NoteBookmark`, `addBookmark:` and `restoreNoteBookmark:inBackground:` in [BookmarksController.m](../../Sources/NoteList/BookmarksController.m); `removeNote:` and `_registerDeletionUndoForNote:` in [NotationController.m](../../Sources/Notes/Storage/NotationController.m).

## How the code works

Tags have both a serialized string and runtime associations. Shared-tag editing computes the intersection, removes that original shared portion from each selected note, then adds the new shared tags while preserving unique ones. Label objects and completion/image caches must remain consistent with those mutations.

A bookmark serializes a note UUID and query, resolving the note against the active collection. Its menu and window are views of that state. Rename updates the bookmark's displayed description; deletion removes the bookmark.

Deletion disconnects labels and external editing, removes membership, drains pending changes before writing a later deletion record, handles the file, registers undo and refilters. The ordering ensures an older pending edit cannot outrank the deletion in journal recovery. Persistent historical deletion metadata and the transient deletion journal event serve different purposes.

## Checkpoint

Calculate the shared-tag example from the [behavior doc](../user-behavior-design.md#organizing-notes) by hand. Then explain why deletion must coordinate four subsystems beyond removing an object from an array.

**Expected explanation:** If one note has `work, alpha` and another has `work, beta`, their shared set is `work`. Replacing it with `done` produces `done, alpha` and `done, beta`: the unique tags survive. Deletion must also disconnect labels, update bookmark state, end external editing, order journal records, handle any backing file and register undo.

**Read alongside:** [BookmarkTests](../../Tests/NoteList/BookmarkTests.m), [LabelImageTests](../../Tests/NoteList/LabelImageTests.m), `testJournalEditAndDeletionRecovery` in [NativeStorageTests](../../Tests/Notes/Storage/NativeStorageTests.m).

---

[Previous: 08](08-editor-text-system.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 10](10-automatic-saving-and-snapshots.md)
