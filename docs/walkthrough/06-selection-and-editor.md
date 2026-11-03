# 06 — Follow selection into the editor

Follow a selected note into the text view while keeping the original query and selection stable.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 05](05-search-keystroke.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 07](07-creation-and-mutation.md)

## Source route

**Read in order:** `processChangedSelectionForTable:`, `_setCurrentNote:`, `displayContentsForNoteAtIndex:`, `setEmptyViewState:`, `fieldSearchString`, `cacheTypedStringIfNecessary:`, `notationListMightChange:` and `notationListDidChange:` in [AppController.m](../../Sources/Application/AppController.m); `viewingLocation` and `setViewingLocation:` in [NotesTableView.m](../../Sources/NoteList/NotesTableView.m).

## How the code works

One selection makes the editor visible and swaps in the note's attributed body. Before switching, the outgoing selection is saved unless it was automatic, and its body search cache is refreshed. The new note's range is validated, search matches may be temporarily highlighted, and the editor scrolls to the selected range.

The search field can now display a title even though the collection is still filtered by a shorter query. The typed-string cache preserves that distinction and supplies snapback. With zero or multiple selections, the body gives way to an empty/selection-status view.

Follow a later sort: the controller saves selected note objects and the viewing position, reloads the table, maps those objects to new filtered indexes and restores the view. During typing, flags suppress restoration that would fight the new search. During inline cell editing, `notationListShouldChange:` can defer the update altogether.

The [selection-state diagram](../user-behavior-design.md#main-window-and-selection-states) shows the user-visible transitions behind this controller code.

## Checkpoint

Explain why preserving row 3 is insufficient after a sort, and why copying the visible field title back into the search query would change behavior.

**Expected explanation:** If Trip checklist is selected after typing trip, the visible field may show the full title while the filter still represents trip. The cached typed string retains that query. Before a list reload, saving the selected note objects allows their new row indexes to be found afterward; retaining the old row number could reveal a different note.

---

[Previous: 05](05-search-keystroke.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 07](07-creation-and-mutation.md)
