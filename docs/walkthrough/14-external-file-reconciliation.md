# 14 — Reconcile edits made outside the app

Explain how folder monitoring discovers changes while preserving note identity and pending local edits.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 13](13-compatibility-and-encryption.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 15](15-capture-and-export.md)

## Source route

**Read in order:** `databaseSettingsChangedFromOldFormat:` in [NotationController.m](../../Sources/Notes/Storage/NotationController.m); `FSEventsCallback`, `_configureDirEventStream`, `synchronizeNotesFromDirectory`, `makeNotesMatchCatalogEntries:ofSize:`, `processNotesAddedByCNID:removed:`, `processNotesAddedByContent:removed:` and `modifyNoteIfNecessary:usingCatalogEntry:` in [NotationDirectoryManager.m](../../Sources/Notes/Storage/NotationDirectoryManager.m); `updateFromCatalogEntry:` in [NoteObject.m](../../Sources/Notes/Model/NoteObject.m); `processDeletedNotes` in [DeletionManager.m](../../Sources/Notes/Storage/DeletionManager.m).

## How the code works

File monitoring is enabled for individual-file formats. FSEvents schedules reconciliation on the main queue; the app scans metadata and compares the catalog with notes in memory. Matching filenames are checked for changes. Apparent additions and removals receive further identity/content matching so a rename need not become a new note.

For a changed file, pending local writes determine the conflict outcome. Without pending edits, the existing note loads the external data and the visible editor refreshes through the delegate. With a pending local edit, NV favors its current version. Missing files go through a separate removal/restoration UI controlled by the database's file-deletion preference.

Follow a file save that replaces its inode and a notes-folder rename as two different identity problems. Consult [DiskUUIDEntry](../../Sources/Notes/Model/DiskUUIDEntry.m), [BufferUtils](../../Sources/Notes/Storage/BufferUtils.c) and URL bookmark helpers when the per-volume/date details become relevant.

## Checkpoint

Explain why a filesystem notification triggers a scan instead of directly editing a note, and why importing an arbitrary file once does not establish this monitoring relationship.

**Expected explanation:** A filesystem event is a reason to rescan; it is not a complete instruction to replace one note. The catalog comparison and later identity/content passes decide whether a change is an edit, rename, addition or removal. Importing a file once creates note content through the importer. Monitoring is instead a relationship between the active collection's storage format, its folder and its backing files.

**Read alongside:** `testPlainTextStorageAndLocalFileMonitoring`, `testArchivedPlainTextNotesStillMatchTheirFiles` and `testEmptiedNotesFolderOffersToDeleteEveryNote` in [NativeStorageTests](../../Tests/Notes/Storage/NativeStorageTests.m).

---

[Previous: 13](13-compatibility-and-encryption.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 15](15-capture-and-export.md)
