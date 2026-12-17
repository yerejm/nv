# Notational Velocity user behavior design

Notational Velocity is a native macOS app for quickly finding and editing a personal collection of text notes. Its central interaction is a single **Search or Create** field: type to narrow the collection, select an existing note to edit it, or press Return without a selected note to create one from the typed title. Notes save automatically.

This describes the behavior implemented at source revision `8abf20a`, reviewed on 2026-10-11. It describes the current product rather than proposing new features. The companion [architecture](architecture.md) explains the machinery behind these behaviors; the [code walkthrough](code-walkthrough.md) provides a reading sequence.

## Product model

The app presents one active notes collection in one main window. A note has a title, body, tags, creation date and modification date. Notes also have a persistent identity, so a bookmark or copied note URL can continue to identify a note after its title changes.

The collection lives in a chosen folder. Users can keep notes together in a database or expose them as individual text, RTF or HTML files. Search operates on the collection loaded in the app. The current implementation has no active cloud account or remote synchronization workflow; local folder monitoring and explicit URL imports are separate features.

The interaction favors a short cycle: bring the app forward, type a few words, read or write, then return to the previous task. There is no Save command in that cycle. Basic text styles, links and writing aids enrich the body without making each note a page-layout document.

Sources: [AppController](../Sources/Application/AppController.m), [NoteObject](../Sources/Notes/Model/NoteObject.h), [NotationPrefs](../Sources/Notes/Storage/NotationPrefs.m), [main menu](../Resources/Base.lproj/MainMenu.xib).

## Main window and selection states

The main window contains a search/title field, a note list and an editor. The list can sit above the editor in the stacked layout or beside it in the widescreen layout. The field shows the query while searching and the title when a note is selected; the original query is retained for returning to the results.

| State | What appears | Main available action |
| --- | --- | --- |
| No selection and empty field | Collection list and empty-state view | Type a search or new title |
| Query without a selected note | Matching notes, possibly none, and empty-state view | Select a result or press Return to create |
| Exactly one note selected | Its title and body | Edit, rename, tag, copy URL, export, print or edit externally |
| Multiple notes selected | Selected rows and a selection status in place of the body | Shared tags, deletion, export and other enabled batch commands |
| List collapsed with a note selected | Editor with note title in the window title area | Write, expand the list or return to search |

```mermaid
stateDiagram-v2
    direction LR
    state "Search field: no selected note" as Searching
    state "One note selected" as Selected
    state "Body editing" as Editing

    Searching --> Selected: Select result / complete title
    Selected --> Searching: Clear search / type without completion
    Searching --> Editing: Return: create note
    Selected --> Editing: Return: edit selected note
    Editing --> Selected: Focus Search or Create
```

This diagram follows the shared field and the move into the editor; the table above also covers multiple selection and collapsed layout. The no-selection state includes an empty field: Return then creates “Untitled Note.” Typing can leave the app in the same state; it never creates a note. Title completion depends on the setting, a prefix match and an insertion rather than a deletion. Clearing or cancelling search removes the query and selection. Escape in the editor may first be handled by Find or text completion. Focusing Search or Create preserves the selected note until a later action changes selection.

The editor displays one note at a time. Multiple selection does not concatenate bodies. Commands depend on selection count and storage capabilities. Show in Finder, for example, depends on individual note files.

The list supports title, tags, date modified and date added, with configurable columns and sorting. Initially, notes sort by most recently modified and body previews are enabled. Widescreen rows combine information in a compact cell presentation. Ordinary refreshes preserve selection and scroll position where possible; inline renaming or tag editing delays disruptive sorting.

Sources: [selection and menu handling](../Sources/Application/AppController.m), [NotesTableView](../Sources/NoteList/NotesTableView.m), [EmptyView](../Sources/NoteList/EmptyView.m), [defaults](../Sources/Application/GlobalPrefs.m).

## Search and creation

1. Focus Search or Create with ⌘L or the configured application shortcut.
2. Enter a query. Results update as text changes, matching title, body or tags without case sensitivity.
3. With title autocompletion enabled, a matching title prefix can select a note and complete its title. Shorter title prefixes are preferred where relevant, such as `Trip` before `Trip checklist`.
4. Use the list or arrow keys to select a note. Return moves to its body when a note is already selected.
5. Without a selected note, Return creates a note using the field text as its title. An empty field produces the localized title “Untitled Note.”

Ordinary space-separated queries require every token to match somewhere in the note; tokens may match different fields. `trip hotel` can match `trip` in the title and `hotel` in the body. Matching uses substrings. Unquoted searches also split at colons, tabs and line endings. When any double quote is present, quotes become the delimiters instead, allowing a phrase such as `"train tickets"`. This is a small tokenizer rather than a general Boolean or field-qualified query language; mixed quoted and unquoted queries follow that delimiter rule.

Typing alone does not create a note. A matching result also does not by itself prevent creation: whether a note is selected determines what Return does. This matters when autocompletion is disabled or a suggested note is deselected.

Clearing or cancelling the search empties the field, shows the full collection, deselects the note and returns focus to the field. A snapback control returns to the previous query or a previously followed note link. Selecting a result can highlight matching body terms; these temporary highlights disappear when editing begins.

Sources: [search and creation](../Sources/Application/AppController.m), [filtering and prefix selection](../Sources/Notes/Storage/NotationController.m), [substring matching](../Sources/Notes/Model/NoteObject.m), [DualField](../Sources/NoteList/DualField.m).

## Writing and finding within a note

The body is editable text with basic styling, including bold, italic and strikethrough. Imported styling is normalized to the app's body font and supported attributes. Imported attachments are removed; import extracts text rather than preserving the source document's entire layout.

Writing preferences control indentation, continuation of list bullets, bracket and double-quote pairing, right-to-left editing, spelling, text replacement, smart quotes, smart dashes and insertion/deletion spacing. Optional rules underline lines beginning with `#` and strike through text before a trailing TaskPaper-style `@done` tag, including supported dated forms. These are text editing conveniences rather than a full Markdown rendering pipeline.

⌘Return inserts a paragraph below and ⇧⌘Return inserts one above when the editor has focus. At a link, Command-Return opens that link first. Tab can indent or move focus according to settings; Option-Tab always takes the indentation path and Shift-Tab moves focus backward.

Body-editing undo belongs to the individual note. Switching notes restores each note's meaningful saved selection when valid. An automatically highlighted search match is treated differently from a selection the user made.

The View menu can show word count permanently. Holding Option temporarily shows the count for the current note's full body.

Find within a note uses the native find bar and the system find text shared with other apps. It can remain open while switching between selected notes. With no selected note, Find Next selects the first visible result and Find Previous selects the last before searching its body. Ordinary Find does not create or select a note in that state. Deselecting all notes hides the find interface. Collection search and body Find are distinct operations.

Sources: [LinkingEditor](../Sources/Editor/LinkingEditor.m), [indentation](../Sources/Editor/LinkingEditor_Indentation.m), [text rules](../Sources/Editor/AttributedPlainText.m), [word count and selection](../Sources/Application/AppController.m).

## Organizing notes

**Rename.** Rename edits the title in the list. Individual-file storage also manages the filename, making it safe and unique. Copied identity URLs survive a rename. Existing `[[title links]]` are not automatically rewritten when their target title changes.

**Tags.** One note's tags are edited inline with completion from existing tags. For multiple notes, the shared-tag sheet starts with the intersection of their tags. Applying changes replaces only that shared portion and preserves unique tags. Notes tagged `work, alpha` and `work, beta` become `done, alpha` and `done, beta` when `work` is replaced by `done`.

**Delete.** In-app deletion uses the global confirmation preference, initially enabled. It removes the note and its bookmark and supports undo through the collection's undo manager. In individual-file mode, the backing file moves to the Trash. Deletion detected in the folder uses a separate database preference and can offer to remove missing notes or restore their files.

**Bookmarks.** A bookmark stores a selected note and the search context used to reach it. Restoring it restores that query and reveals the note. Up to 27 bookmarks are supported, with numbered shortcuts in three groups. Creating a bookmark requires a selected note.

Sources: [note commands](../Sources/Application/AppController.m), [note mutations](../Sources/Notes/Model/NoteObject.m), [collection deletion](../Sources/Notes/Storage/NotationController.m), [missing files](../Sources/Notes/Storage/DeletionManager.m), [bookmarks](../Sources/NoteList/BookmarksController.m).

## Links and capture from other apps

| Entry point | Result |
| --- | --- |
| Detected URL or email address in a body | Opens through normal system link handling |
| `[[Trip checklist]]` in a body | Searches the active collection for the enclosed text, with title completion while typing |
| Copy URL on a selected note | Copies an `nv://find/...` URL containing title text and a local note identity |
| `nv://find/...` URL | Searches by text and reveals the identity-matched note if a valid identity is supplied and exists in this collection |
| `nv://make/` URL | Creates from supported `title`, `txt` or `html`, and `tags` parameters; body-only input uses pasteboard import |
| macOS selection service | Creates notes from the supplied selection |
| Paste as New Note, paste into the list, or drop on the list | Imports supported content as notes |
| File URLs pasted or dropped into the editor | Inserts links; recognized note files can become `[[title links]]` |
| AppleScript `search` command | Runs collection search |

In `https://example.com] after`, the link ends at `.com`. The closing bracket stays visible as plain text, and later links on the line remain clickable. Brackets around an IPv6 address such as `https://[2001:db8::1]:8080` belong to the link. This behavior was checked on 2026-12-17 against the commit `detect URLs followed by a closing square bracket`.

A title link performs a search; following a missing title does not itself create a destination note. Creation still requires the normal create action. Identity URLs resolve within the active collection, with title search as a fallback when the identity is unavailable.

Sources: [URL and pasteboard routing](../Sources/Application/AppController_Importing.m), [editor paste](../Sources/Editor/LinkingEditor.m), [link detection](../Sources/Editor/AttributedPlainText.m), [note URLs](../Sources/Notes/Model/NoteObject.m), [scripting definition](../Resources/Notation.sdef).

## Import export and external editors

Import accepts files or directories and includes paths for plain text, RTF, RTFD, HTML, Word documents, PDF text, web archives, legacy Stickies and BLOR data, and delimited text. Conversion uses platform text readers and dedicated importers; PDF import depends on extractable text. Imported files become notes rather than establishing ongoing ownership of arbitrary source files. Opening an already recognized file in the active notes folder can instead reveal its existing note.

Pasting a bare supported web URL through the new-note capture path can download and import its contents. The download shows progress, supports cancellation and reports access errors. Pasting into a note's body follows the editor's text/link rules instead.

Export offers plain text, RTF, HTML, Microsoft Word and Microsoft Word XML. The Word XML option suggests a `.docx` extension; its encoding is discussed in the architecture guide. One note uses a save panel; multiple notes use a destination folder with collision handling. Format controls the bytes written, while the filename can have a custom extension or none. Switching formats changes the extension only when it is one of the recognized export-format extensions.

External editing has two paths:

- A compatible editor can open an individual note file directly. Folder monitoring brings saved changes back.
- Otherwise an ODB-capable editor receives a temporary UTF-8 text copy and reports saves and closes to NV. This route returns text, so rich formatting is not preserved through the copy.

Under normal encrypted-database settings, temporary external editing uses a RAM disk created on demand. NV refuses notes whose UTF-8 body exceeds 8 MiB, and refuses the edit if the protected space cannot be created. The space is released when the final tracked session closes, collection resources close, or the app terminates. Unencrypted temporary editing uses a private temporary directory. The external editor's own autosaves, backups and restoration copies remain outside NV's control. An internal `UseInsecureTempEditing` preference bypasses the protected-space policy; it is not a normal Settings control.

Sources: [importer](../Sources/Interchange/AlienNoteImporter.m), [downloads](../Sources/Interchange/URLGetter.m), [exporter](../Sources/Interchange/ExporterManager.m), [editor eligibility](../Sources/Integrations/ExternalEditorListController.m), [ODB bridge](../Vendor/ODBEditor/ODBEditor.m), [editing space](../Sources/Integrations/TemporaryFileCachePreparer.m).

## Storage and automatic saving

| Choice | User-visible consequence |
| --- | --- |
| Single database | Notes stay together in `Notes & Settings`; optional encryption is available |
| Individual plain-text files | Other tools can edit the files; only plain text is represented there |
| Individual RTF files | Other tools can edit files carrying supported styled text |
| Individual HTML files | Notes are exposed through the HTML storage format |

The database and change journal still exist in individual-file modes. This is a managed collection, not merely a loose directory of documents.

Edits enter the in-memory note immediately, then are written automatically after a short pause or by a timer during continuous typing. Leaving the app forces pending note changes through the write path. Quitting attempts a complete database save. These delays mean automatic saving does not guarantee that every keystroke is already durable as soon as it appears onscreen.

At launch, the app opens the remembered folder or creates `Notational Data` under the user's Application Support directory. Holding Option at launch goes directly to choosing a folder. For an unavailable volume, the app attempts to connect behind a cancellable panel. Initialization failures offer another folder or quitting. Initial setup can import legacy data or add localized help notes.

Individual-file mode watches additions, edits, renames and deletions. If an external file changes while NV has unwritten local changes for that note, the current implementation favors NV's pending version; it does not offer a text merge. Allowed extensions and types determine which folder entries count as notes.

Sources: [launch](../Sources/Application/AppController.m), [save scheduling](../Sources/Notes/Storage/NotationController.m), [folder monitoring](../Sources/Notes/Storage/NotationDirectoryManager.m), [storage settings](../Sources/Preferences/NotationPrefsViewController.m).

## Encryption compatibility and recovery

Encryption belongs to single-database storage. Enabling it from individual-file storage requires switching formats; moving back to individual files asks to disable encryption and warns that note files will be written in clear text. Switching to database storage can offer to trash the old individual files.

An encrypted database can request a passphrase when opened or retrieve it from Keychain. Security settings also expose secure text entry and passphrase management. New databases use epoch 5. Older databases retain a compatible format until the user chooses the security upgrade. For encrypted notes, the upgrade adds tamper verification and makes the database unreadable by older NV versions. A copy is retained as `Notes & Settings (before security upgrade)`, retaining the previous format and protection.

After an interrupted session, the app opens the saved database and replays recoverable journal entries. Recovery stops when it encounters records that fail verification, retains the rejected journal as `Interim Note-Changes (unverified)` and reports that some changes could not be restored. On ordinary quit, the journal is removed only when the database flush succeeds.

Sources: [security controls](../Sources/Preferences/NotationPrefsViewController.m), [formats](../Sources/Notes/Storage/NotationPrefs.m), [recovery](../Sources/Notes/Storage/NotationController.m), [journal](../Sources/Notes/Storage/WALController.m).

## Window appearance and desktop presence

In **Settings → Fonts & Colors**, click **Set…** beside **Body Font** to open the macOS Fonts panel. In the grouped family list, bold section headings are larger than the names below them. The list uses system colors for the text and selection in both light and dark appearances. Choosing a regular font or changing its size updates the preview and the notes immediately.

Display settings offer centered text width, System, Black & White, Low Contrast and Custom colors, alternating rows, separators and themed overlay scrollbars. Full screen uses widescreen layout and limits text width, tracking the prior layout, toolbar visibility and editing focus for restoration. A recovery flag restores the ordinary layout if the app quits while full screen temporarily changed it.

The list and search field can collapse when a note is selected, through the View command or a divider double-click. Returning to search expands them. List dimensions are saved separately for stacked and widescreen layouts.

Disabling the Dock icon enables the menu bar icon; disabling the remaining menu bar icon restores the Dock, keeping the app reachable. A menu bar click hides the app when its window is active and main, or brings it forward with search focus otherwise. Right-click or Control-click opens commands, including clipboard capture and Settings. A configurable global shortcut also toggles access.

Closing the main window quits by default, controlled by a preference. Reopening restores saved search, selected note when resolvable, window/list state and bookmarks. Visible strings and dialogs use Base resources and the active English, German, French, Italian, Portuguese and Simplified Chinese resources.

Sources: [window and activation](../Sources/Application/AppController.m), [preferences](../Sources/Application/GlobalPrefs.m), [split view](../Sources/Application/NVSplitView.m), [Settings](../Sources/Preferences/PrefsWindowController.m), [resources](../Resources).

Body font review on 2026-12-17 covered the commit `improve Fonts panel contrast and section headings`.

## Scenarios for a hands on tour

Use an isolated collection for these scenarios:

1. Create `Trip checklist`, add `hotel` to its body and search for `trip hotel`. Explain the match and why Return now edits rather than creates.
2. Disable title completion and compare the selection state for the same query. Clear it and create another note.
3. Add `[[Trip checklist]]` to the second note. Follow it, use snapback, copy the target URL, rename the target and compare the two link types.
4. Give two notes one shared and one unique tag each. Replace the shared tag and verify that the unique tags remain.
5. Open body Find, switch notes, deselect all and use Find Next. Compare with collection search.
6. Switch to individual files. Edit externally while NV has no pending edit. Explore missing-file recovery separately from in-app deletion.
7. Quit and reopen, checking content and selection. Explore encryption and external editing with disposable notes and a compatible installed editor.

Existing examples appear in [NativeStorageTests](../Tests/Notes/Storage/NativeStorageTests.m), [NativeLinkRoutingTests](../Tests/Application/NativeLinkRoutingTests.m), [NativeActivationTests](../Tests/Application/NativeActivationTests.m) and the [GUI acceptance driver](../Tests/Tools/IsolatedLaunch.m). The [walkthrough](code-walkthrough.md) connects these scenarios to source entry points.

