# 10 — Trace automatic writes and full snapshots

Separate in-memory updates, scheduled note writes, journal synchronization and full database snapshots.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 09](09-tags-bookmarks-and-deletion.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 11](11-file-identity-and-replacement.md)

## Source route

**Read in order:** `scheduleWriteForNote:`, `synchronizeNoteChanges:`, `flushAllNoteChanges` and `flushEverything` in [NotationController.m](../../Sources/Notes/Storage/NotationController.m); `writeUsingCurrentFileFormat` and `writeUsingJournal:` in [NoteObject.m](../../Sources/Notes/Model/NoteObject.m); `initWithNotes:deletedNotes:prefs:` and `frozenDataWithExistingNotes:deletedNotes:prefs:` in [FrozenNotation.m](../../Sources/Notes/Storage/FrozenNotation.m).

## How the code works

Keep a timeline for one body edit. First the note enters `unwrittenNotes` and the snapshot becomes dirty. A 2.7-second delayed callback is reset by further edits; a separate 15-second timer is not. App resignation and explicit operations can force synchronization sooner. Run-loop availability still controls when scheduled work executes.

Synchronization emits individual note files if enabled and appends journal records. Journal synchronization to disk is separately scheduled. A full flush drains these changes, explicitly synchronizes the journal, archives all notes, compresses the inner archive, optionally encrypts it and archives the outer envelope.

Track `notesChanged`, `unwrittenNotes` and `shouldWriteToFile` separately. Clearing one does not mean every representation is current. The name `flushEverything` additionally includes journal rotation; `flushAllNoteChanges` does not itself remove the journal. Note the difference between logged subordinate errors and a returned snapshot failure.

## Checkpoint

Explain what has happened after a note appears onscreen, after the coalesced write, after journal `fsync`, and after a successful full snapshot. The 15-second timer is not a full database rewrite timer.

**Expected explanation:** A visible edit has reached the text view and model, not necessarily disk. The coalesced write updates enabled note files and appends a journal record; journal fsync is a later durability boundary. A full flush serializes the collection snapshot. The timers shorten the gap between changes and writes, but neither a refreshed preview nor the 15-second timer means that a full database snapshot has succeeded.

**Optional breakpoints:** `-[NotationController synchronizeNoteChanges:]` and `-[NotationController flushAllNoteChanges]`.

---

[Previous: 09](09-tags-bookmarks-and-deletion.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 11](11-file-identity-and-replacement.md)
