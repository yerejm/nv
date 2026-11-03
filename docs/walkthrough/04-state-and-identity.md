# 04 — Inventory the state before following events

Separate authoritative objects from views, caches and identity mechanisms.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 03](03-launch-and-collection.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 05](05-search-keystroke.md)

## Source route

**Read in order:** [NotationController.h](../../Sources/Notes/Storage/NotationController.h), [NoteObject.h](../../Sources/Notes/Model/NoteObject.h), [FastListDataSource.h](../../Sources/NoteList/FastListDataSource.h), [NoteObject.m](../../Sources/Notes/Model/NoteObject.m) `initWithNoteBody:title:delegate:format:labels:`, and [SynchronizedNoteMixIns.h](../../Sources/Notes/Model/SynchronizedNoteMixIns.h).

## How the code works

The state has three distinct roles: the controller's authoritative `allNotes`, the filtered C-pointer array and the currently displayed note. The filtered array does not own notes. A current row index is meaningful only inside the present filtered ordering.

Separate durable note fields from runtime caches. UUID, content, dates, filename, encoding and format participate in storage. Lowercase C strings, cached match positions, preview strings, label associations and prefix-parent links accelerate or decorate interaction. A note also owns its undo manager and remembers a selected range.

The mixin file contains method implementations included by both live and deleted note classes. Equality is UUID-based. `youngerThanLogObject:` actually compares whether the receiver's LSN is less than the incoming record's; reading its body prevents a misleading interpretation of the name.

## Checkpoint

Distinguish note UUID, file inode and filtered row index. Only one is the durable identity used by a copied note URL.

**Expected explanation:** A note UUID survives a title change and is the lookup key carried by an identity URL. An inode identifies a filesystem object and may change when an editor replaces a file. A row index identifies a position in the current filtered ordering and can change on the next sort. Saving the row index cannot preserve the same note across all three operations.

---

[Previous: 03](03-launch-and-collection.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 05](05-search-keystroke.md)
