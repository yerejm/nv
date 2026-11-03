# 11 — Descend into file identity and replacement

Descend from snapshot saving into file verification, identity and replacement failure paths.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 10](10-automatic-saving-and-snapshots.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 12](12-journal-recovery.md)

## Source route

**Read in order:** `storeDataAtomicallyInNotesDirectory:withName:destinationRef:verifyWithSelector:verificationDelegate:`, `uniqueFilenameForTitle:fromNote:` and `refreshFileRefIfNecessary:withName:` in [NotationFileManager.m](../../Sources/Notes/Storage/NotationFileManager.m); `verifyDataAtTemporaryFSRef:withFinalName:` in [NotationController.m](../../Sources/Notes/Storage/NotationController.m); [NVFileReference.h](../../Sources/Notes/Storage/NVFileReference.h) and the corresponding path, read/write and exchange functions in [NVFileReference.c](../../Sources/Notes/Storage/NVFileReference.c).

## How the code works

The category implements the high-level storage operation on the same `NotationController` instance. A temporary file in the notes directory receives the candidate bytes. For a database, the callback reads them back through the decoding/decryption path and checks structural consistency. Only then is the destination replaced.

At the C layer, references carry volume, inode and path. Resolution and opening check identity rather than assuming a pathname still denotes the same object. Replacement copies metadata and uses a swap primitive where possible; the fallback retains the old file through a multi-rename sequence. Read the failure exits as well as the happy path.

## Checkpoint

Explain why saving must refresh references and preserve metadata, and why successful decode/count/length checks are weaker than byte-for-byte equality. Do not assume the multi-rename fallback is a single atomic transaction.

**Expected explanation:** A saved pathname can refer to a different filesystem object after replacement, so references need identity checks and refreshes. Preserving destination metadata avoids treating every save as an unrelated new document. Read-back verification checks decodability and selected structural properties; equal note counts and body lengths do not establish equality of every note field. The rename fallback also has intermediate states that an atomic swap does not.

**Read alongside:** `testFileReferenceTracksRenameAndRejectsReplacement`, `testAtomicExchangePreservesDestinationMetadata` and `testExchangeFallbackPreservesBothFiles` in [NativeStorageTests](../../Tests/Notes/Storage/NativeStorageTests.m).

---

[Previous: 10](10-automatic-saving-and-snapshots.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 12](12-journal-recovery.md)
