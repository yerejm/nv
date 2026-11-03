# 12 — Replay a journal after interruption

Read journal records as ordered versions of notes and deletions, then reconnect recovery to startup.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 11](11-file-identity-and-replacement.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 13](13-compatibility-and-encryption.md)

## Source route

**Read in order:** [WALController.h](../../Sources/Notes/Storage/WALController.h); `writeEstablishedNote:`, `writeRemovalForNote:`, `_encryptAndWriteData:` and `synchronize` in [WALController.m](../../Sources/Notes/Storage/WALController.m); then `recoverNextObject` and `recoveredNotes` in the same file; `initializeJournaling` and `processRecoveredNotes:` in [NotationController.m](../../Sources/Notes/Storage/NotationController.m).

## How the code works

The writer increments a note's sequence number before recording an established version. Deletion increments it again and writes a `DeletedNoteObject`. Records are archived, compressed and sealed; the file can use compatible or authenticated framing. Failed or partial writes can leave data buffered for another attempt.

The reader identifies the format, validates lengths and integrity, decrypts/decompresses and decodes one object at a time. The recovered dictionary keeps newer records by UUID. The collection compares those against its loaded snapshot, replacing older notes, adding recovered notes and applying newer removals.

Trace the journal lifecycle carefully: load snapshot, encounter existing journal, recover, attempt a full flush, retire or destroy the old journal, create a new writer, and carry recovered records forward if necessary. Verification rejection stops replay and preserves the rejected journal under a separate name. This is ordered record replay, not reconstruction from text diffs.

The [recovery sequence diagram](../architecture.md#startup-recovery-and-compatibility) shows the snapshot and journal ordering, including verification rejection and the failed-flush fallback.

## Checkpoint

For a snapshot at LSN 4 and journal entries edit 5, edit 6, delete 7, explain the final state. Explain why a rejected record does not imply that every earlier valid record must be discarded.

**Expected explanation:** For one UUID, accepted records at LSN 5, 6 and 7 reduce to the record at 7. If it is a deletion and the snapshot's note is at 4, recovery removes that note. A rejected record stops further reading but does not invalidate earlier accepted records. Recovery then attempts to snapshot accepted changes and establish a new journal; a failure in one of those steps must be traced separately from record selection.

**Read alongside:** `testStartupRecoversUnsavedEditAndDeletion`, `testTamperedJournalRecordsAreRejected` and `testStartupKeepsTamperedJournalAside` in [NativeStorageTests](../../Tests/Notes/Storage/NativeStorageTests.m).

---

[Previous: 11](11-file-identity-and-replacement.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 13](13-compatibility-and-encryption.md)
