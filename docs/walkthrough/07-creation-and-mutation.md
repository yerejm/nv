# 07 — Create and mutate the example note

Trace creation and the setter contracts that connect body, title and tag changes to the rest of the app.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 06](06-selection-and-editor.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 08](08-editor-text-system.md)

## Source route

**Read in order:** `fieldAction:`, `createNoteIfNecessary`, `textDidBeginEditing:` and `textDidChange:` in [AppController.m](../../Sources/Application/AppController.m); `addNewNote:` and `_addNote:` in [NotationController.m](../../Sources/Notes/Storage/NotationController.m); `setContentString:`, `setTitleString:`, `setLabelString:` and `makeNoteDirtyUpdateTime:updateFile:` in [NoteObject.m](../../Sources/Notes/Model/NoteObject.m).

## How the code works

Return in the field calls `createNoteIfNecessary` and focuses the editor. If `currentNote` already exists, no new object is created. Otherwise the field supplies a title, the editor supplies an attributed body and the collection supplies the storage format. The new note gets a UUID and dates.

`_addNote:` is the membership gate: it sets the delegate and inserts into `allNotes`. `addNewNote:` then marks dirty, builds prefix connections, synchronizes immediately, sorts/refilters and asks the app to reveal the note for editing. Notice that merely typing a query never reaches this gate.

A body edit later reaches `setContentString:`. That updates body and preview, invalidates the UTF-8 search cache, sends attribute notifications and schedules persistence. Title and tag mutations have additional filename, label-association and sorting effects. Direct field assignment would bypass these contracts.

The [body-representation diagram](../architecture.md#state-representations-and-invariants) separates the editor copy, model body, previews, search buffers and persisted forms.

## Checkpoint

Draw the difference between creating a note, changing its body and renaming it. Identify the common dirty/write scheduling path and the side effects unique to each.

**Expected explanation:** Creation establishes a new UUID and collection membership, then schedules and immediately synchronizes its initial state. Editing keeps that identity and updates body-derived state. Renaming keeps identity too, but also changes title search data and may require filename and sort updates. Each mutation needs the relevant setter and dirty path; changing only the underlying string misses these effects.

---

[Previous: 06](06-selection-and-editor.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 08](08-editor-text-system.md)
