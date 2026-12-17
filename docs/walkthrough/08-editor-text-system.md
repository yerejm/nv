# 08 — Read the editor as a text system extension

Understand how LinkingEditor extends AppKit's editing, link, find and undo behavior.

Source baseline: the commit `detect URLs followed by a closing square bracket`. Last checked against source: 2026-12-17. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 07](07-creation-and-mutation.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 09](09-tags-bookmarks-and-deletion.md)

## Source route

**Read in order:** `awakeFromNib`, `shouldChangeTextInRange:replacementString:`, `didChangeText`, `performKeyEquivalent:`, `insertText:replacementRange:`, `performTextFinderAction:` and `readSelectionFromPasteboard:type:` in [LinkingEditor.m](../../Sources/Editor/LinkingEditor.m); [AttributedPlainText.m](../../Sources/Editor/AttributedPlainText.m); [LinkingEditor_Indentation.m](../../Sources/Editor/LinkingEditor_Indentation.m).

## How the code works

Start from AppKit's text system, then identify the additions. Before a change, the editor determines the affected line region and invalidates the find helper's view of the string. Afterward it recalculates links, done-tag strikes and heading attributes, considers note-title completion, and lets the normal text notification update the model.

In `addLinkAttributesForRange:`, trace `https://example.com] then https://example.org`. The first closing bracket can cause `NSDataDetector` to miss both URLs. The `bracketAfterHost` expression replaces the delimiter with a space in the detector input, preserving IPv6 brackets and UTF-16 offsets. The method reads matched text from the original range, trims unmatched closing brackets in paths and queries, and applies double-bracket note links last. [HyperlinkTests](../../Tests/Editor/HyperlinkTests.m) checks these offsets after an emoji on an edited line in `testClosingBracketDoesNotHideLaterLinksInEditedLine`.

Follow `[[Trip checklist]]`: the attributed-string helper assigns an `nv` search link; completion asks the app controller for prefixed note titles; clicking routes the URL back to the app. Follow a pasted file: the editor asks the importing category to turn recognized notes into bracket links and other files into file URLs. Pasting into the list uses a different import-as-note path.

Inspect keyboard precedence: Command-Return first attempts link opening, then paragraph insertion. Pairing respects selection and neighboring text. The indentation category changes line text, while native spelling and substitution settings also synchronize with preferences.

Finally inspect `NSTextFinder`: it is separate from collection search, uses the editor as client, and needs notification before note contents are replaced.

## Checkpoint

Explain which transformations alter persistent attributed text and which search highlights are temporary layout attributes. Distinguish editor undo from collection undo.

**Expected explanation:** A bracket link is stored as an attributed link whose destination is a note-search URL; the literal text still names a query. In contrast, highlighting a body search match uses temporary presentation attributes that can disappear when editing begins. Body undo comes from the note's undo manager; a collection operation such as deleting that note has a different undo scope.

**Read alongside:** [HyperlinkTests](../../Tests/Editor/HyperlinkTests.m), [CursorTests](../../Tests/Editor/CursorTests.m), and the Find/paragraph checks in [IsolatedLaunch.m](../../Tests/Tools/IsolatedLaunch.m).

---

[Previous: 07](07-creation-and-mutation.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 09](09-tags-bookmarks-and-deletion.md)
