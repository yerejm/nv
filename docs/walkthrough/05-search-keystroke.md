# 05 — Trace a search keystroke

Trace incremental collection search and distinguish matching from title completion.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 04](04-state-and-identity.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 06](06-selection-and-editor.md)

## Source route

**Read in order:** `textView:shouldChangeTextInRange:replacementString:` and `lastLengthReplaced` in [DualField.m](../../Sources/NoteList/DualField.m); `controlTextDidChange:` in [AppController.m](../../Sources/Application/AppController.m); `filterNotesFromString:`, `filterNotesFromUTF8String:forceUncached:` and `updateTitlePrefixConnections` in [NotationController.m](../../Sources/Notes/Storage/NotationController.m); `filterArrayUsingFunction:context:` in [FastListDataSource.m](../../Sources/NoteList/FastListDataSource.m); `noteContainsUTF8String` in [NoteObject.m](../../Sources/Notes/Model/NoteObject.m).

## How the code works

Trace `trip` → `trip h` → `trip hotel`. The field first records whether this edit inserted or removed text. The controller lowercases the query. The filter decides whether the query extends its predecessor, allowing reuse of the prior subset, or requires starting again from `allNotes`.

For each token, the predicate searches the title, body and tags with `strstr`. A token may appear in any field, but each additional token must also match. Cached pointers avoid restarting some searches. The final phase chooses a title-prefix completion independently of token filtering, consulting shorter prefix-parent notes when appropriate.

Return to `controlTextDidChange:` and inspect the conditions for selecting and completing that result. Backspacing and ordinary insertion need not have the same selection outcome. Quote handling is a delimiter switch, not a separate parser with a full query grammar.

## Checkpoint

Explain both why `trip hotel` can match across two fields and why deleting characters requires rebuilding the result set. Explain why a result can exist without being selected.

**Expected explanation:** For a note titled Trip checklist with hotel in its body, both tokens of trip hotel succeed even though they match different fields. Extending a query can only narrow the previous matches; deleting characters may admit notes already excluded, so filtering must restart. Selection has a further policy check involving completion settings, a preferred prefix and whether text was inserted.

**Optional breakpoint:** `-[NotationController filterNotesFromUTF8String:forceUncached:]`.

---

[Previous: 04](04-state-and-identity.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 06](06-selection-and-editor.md)
