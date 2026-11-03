# 15 — Follow all capture and export entry points

Follow the app's many input routes into note creation and its output routes into file encoding.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 14](14-external-file-reconciliation.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 16](16-external-editors.md)

## Source route

**Read in order:** `application:openURLs:` and `createFromSelection:userData:error:` in [AppController.m](../../Sources/Application/AppController.m); `addNotesFromPasteboard:` and `interpretNVURL:` in [AppController_Importing.m](../../Sources/Application/AppController_Importing.m); `openFiles:` in [NotationController.m](../../Sources/Notes/Storage/NotationController.m); `noteWithFile:` and `importURLInBackground:linkTitle:receptionDelegate:` in [AlienNoteImporter.m](../../Sources/Interchange/AlienNoteImporter.m); [URLGetter.m](../../Sources/Interchange/URLGetter.m); [ExporterManager.m](../../Sources/Interchange/ExporterManager.m).

## How the code works

These paths converge on creating normalized note objects and adding them through the collection controller. Pasteboard handling distinguishes files, URLs, native NV styled text, RTF/HTML and plain text. A bare web URL can start a download; selected text accompanied by a source URL can instead become a note with source attribution. Imported attachments and unsupported styles are stripped or normalized.

For `nv://find`, trace query selection before optional UUID resolution. `nv://make` parses body/title/tags and reuses pasteboard conversion when needed. For export, trace UI format selection into `NoteObject.exportToDirectoryRef:withFilename:usingFormat:overwrite:`. Filename extension policy and byte encoding are deliberately separate.

Finish by reading [SearchCommand.m](../../Sources/Editor/SearchCommand.m) and [Notation.sdef](../../Resources/Notation.sdef). AppleScript search is another route into the same application search method.

## Checkpoint

Compare opening a known local note file, importing an unrelated text file, pasting its path into an editor, and exporting a note with a custom extension.

**Expected explanation:** Opening a known backing file can reveal its existing note; importing an unrelated file creates normalized note content. Pasting a file into the editor can insert a link, while pasting into the list can import it as a note. Export chooses bytes from the selected format independently of the chosen extension, so the filename alone cannot establish how the output was encoded.

**Read alongside:** [PasteboardImportTests](../../Tests/Application/PasteboardImportTests.m) and [NativeLinkRoutingTests](../../Tests/Application/NativeLinkRoutingTests.m).

---

[Previous: 14](14-external-file-reconciliation.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 16](16-external-editors.md)
