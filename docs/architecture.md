# Notational Velocity architecture

Notational Velocity is an Objective-C and C AppKit application. Its central runtime relationship is `AppController → NotationController → NoteObject`: the first coordinates interaction, the second owns the collection and persistence, and each note carries content, identity and derived display/search state. Custom AppKit views, categories and file utilities surround this core.

This describes source revision `8abf20a`, reviewed on 2026-10-11. Read the [user behavior design](user-behavior-design.md) for product semantics and the [code walkthrough](code-walkthrough.md) for a sequential source tour. Arrows below describe calls or data flow, not a strict layering boundary; the implementation has callbacks and direct dependencies in both directions.

## Runtime map

```mermaid
flowchart TD
    Entry[main.m and NSApplicationMain] --> Nib[MainMenu nib]
    Nib --> App[AppController]
    App --> Field[DualField]
    App --> Table[NotesTableView]
    App --> Editor[LinkingEditor]
    App --> Store[NotationController]
    Store --> Notes[NoteObject collection]
    Store --> List[FastListDataSource]
    List --> Table
    Store --> Snapshot[FrozenNotation]
    Store --> WAL[WALStorageController and WALRecoveryController]
    Store --> Directory[NotationDirectoryManager category]
    Store --> Files[NotationFileManager category]
    Files --> Refs[NVFileReference C utilities]
    Snapshot --> DB[Notes and Settings file]
    WAL --> Journal[Interim Note Changes file]
    Directory <--> Individual[Individual note files]
    Files --> Individual
    Global[GlobalPrefs] --> App
    Global --> Editor
    Global --> Table
    Store --> Local[NotationPrefs]
    Local --> Snapshot
    App --> Import[Import and export controllers]
    Notes --> ODB[ODBEditor]
    ODB --> Space[TemporaryFileCachePreparer]
```

The graph is a guide to responsibilities. `NoteObject`, for example, calls back into its `NotationController` delegate to schedule writes; the controller then calls back into `AppController` to refresh the UI. Model objects also generate previews, draw tags, serialize themselves and participate in external editing. This is a controller-centered desktop application with substantial model/view coupling.

## Build and composition

[main.m](../Sources/Application/main.m) calls `NSApplicationMain`. [Info.plist](../Configuration/Info.plist) names `MainMenu` as the main nib, declares document types, the `nv` URL scheme, Services and the AppleScript dictionary. [MainMenu.xib](../Resources/Base.lproj/MainMenu.xib) instantiates the initial objects and connects outlets and actions. Reading only `main.m` misses most of the composition root.

`AppController.awakeFromNib` assigns delegates and constructs runtime chrome. The C function `outletObjectAwoke` waits until the controller, table, editor, empty view and split view have all awakened before `setupViewsAfterAppAwakened` runs. This compensates for nib awakening order. `applicationDidFinishLaunching:` then resolves the notes folder, constructs the collection controller, installs it and processes deferred open-file/URL requests. `runDelayedUIActionsAfterLaunch` completes menus, appearance, bookmarks, hotkeys and Services setup.

The [Xcode project](../Notation.xcodeproj/project.pbxproj) enables ARC and targets macOS 15.0. C allocation, Core Foundation ownership and `__unsafe_unretained` references still require explicit care. [Notation_Prefix.pch](../Configuration/Notation_Prefix.pch) imports shared archive, logging, AppKit and file-reference helpers, explaining symbols that appear without a local import.

Production source membership is explicit in Xcode build phases. Physical folders and Xcode groups are organizational, not module boundaries. The project has no Swift package or JavaScript frontend. `Vendor/ODBEditor` contains the external-editor protocol bridge; hotkey and split-view implementations are now in `Sources/Application`.

## Components and ownership

| Component | State and responsibility | Important boundary |
| --- | --- | --- |
| [AppController](../Sources/Application/AppController.h) | Current note, typed query cache, selection restoration, window undo, commands, activation and layout | Coordinates UI; delegates collection changes to `NotationController` |
| [NotationController](../Sources/Notes/Storage/NotationController.h) | Authoritative `allNotes`, filtered list, tags, sort state, unwritten set, journal and database preferences | One active notes folder per controller |
| [NoteObject](../Sources/Notes/Model/NoteObject.h) | UUID, title, attributed body, tags, dates, filename, format, selection, undo and caches | Calls its delegate when attributes or persistence state change |
| [FastListDataSource](../Sources/NoteList/FastListDataSource.h) | Mutable C array of non-owning note pointers | A filtered projection; lifetime comes from the collection |
| [NotesTableView](../Sources/NoteList/NotesTableView.m) | Columns, row presentation, inline editing, navigation, drag/drop and view position | Translates rows into note operations via data source and delegate |
| [DualField](../Sources/NoteList/DualField.m) | Search cell, clear/snapback controls, followed-link history, replacement tracking | Typing/filtering policy is mainly in `AppController` |
| [LinkingEditor](../Sources/Editor/LinkingEditor.m) | Live `NSTextStorage`, find helper, typing behavior, link handling and text layout | Changes are copied into the current note by the controller |
| [GlobalPrefs](../Sources/Application/GlobalPrefs.m) | `NSUserDefaults`, app-wide appearance/behavior, bookmarks and remembered collection location | Broadcasts changes through selector-based callbacks |
| [NotationPrefs](../Sources/Notes/Storage/NotationPrefs.m) | Per-database format, encryption parameters, file filters and legacy metadata | Archived with the collection; can trigger controller flushes |
| [FrozenNotation](../Sources/Notes/Storage/FrozenNotation.m) | Serialized collection envelope | Converts live notes into a compressed, optionally encrypted snapshot |
| [WALController](../Sources/Notes/Storage/WALController.m) | Journal file descriptor, buffered records, encryption and recovery | Records changed notes and deletions between full snapshots |
| [DeletionManager](../Sources/Notes/Storage/DeletionManager.m) | Pending externally missing files and their recovery UI | Distinct from the app's direct Delete command |

`NotationDirectoryManager` and `NotationFileManager` are Objective-C categories on `NotationController`, not separate controller instances. They extend the same object and access its fields. Likewise `AppController_Importing` and `LinkingEditor_Indentation` organize methods without introducing new runtime owners.

## State representations and invariants

A note's UUID is durable identity. Its title and filename can change; a filtered row number is only a current presentation location. `NoteBookmark` and copied `nv` URLs preserve UUIDs, while bracket links encode search text. Selection preservation therefore saves note objects and finds their new row indexes after a reload.

There are several versions of the same body for different purposes:

- The editor's `NSTextStorage` is the live displayed text.
- `NoteObject.contentString` is the mutable attributed body held by the collection.
- Lowercase UTF-8 buffers support substring search.
- `tableTitleString` and truncation metadata support list previews.
- Serialized note data, journal entries and optional individual files are persistence representations.

`setContentString:` copies text, updates the preview, invalidates the search cache and marks the note dirty. `_setCurrentNote:` saves a meaningful selection and refreshes the outgoing note's search cache; `textDidEndEditing:` also refreshes it. Any new editing route must preserve these side effects.

```mermaid
flowchart TD
    Editor["LinkingEditor: live NSTextStorage"] -->|textDidChange notification| App["AppController"]
    App -->|setContentString: copies text| Body["NoteObject.contentString"]
    Body -->|selection displays a copy| Editor
    Body -->|rebuild preview| Preview["tableTitleString"]
    Preview -->|attribute notification and redraw| Rows["Note list rows"]
    Body -.->|invalidate| Cache["Lowercase UTF-8 body cache"]
    Boundary["End editing, switch note or quit"] -->|refresh if invalid| Cache
    Cache -->|substring matching| Search["Collection search"]
    Body -->|mark dirty| Pending["Snapshot dirty; note queued in unwrittenNotes"]
    Pending -->|coalesced synchronization| Journal["Journal records"]
    Pending -->|synchronization when enabled| Files["Individual note files"]
    Pending -->|full flush| Snapshot["FrozenNotation snapshot"]
```

The arrows name update triggers, not shared storage: editing and displaying a note copy attributed text between two objects. Preview generation happens during the body setter, while the body search buffer is invalidated there and refreshed at an editing boundary. Persistence has its own scheduling and full-flush boundaries; a fresh row preview does not establish that the same content is already on disk.

`notesChanged` means the collection snapshot needs saving. `unwrittenNotes` coalesces changes awaiting note-file/journal writes. `shouldWriteToFile` belongs to an individual note. These flags are not interchangeable. Separate-file reconciliation can update memory from disk and mark the snapshot dirty without redundantly rewriting the same content to a journal.

Undo has two scopes. Each note lazily owns an undo manager for its body; the window/collection undo manager handles collection-level operations such as deletion. Installing a new collection clears old window undo actions. Deleted journal records carry UUID and sequence information; the archived `deletedNotes` set retains historical service metadata only when relevant metadata exists. It is not a user-facing Trash containing every deleted note.

Sources: [content and dirty state](../Sources/Notes/Model/NoteObject.m), [collection mutation](../Sources/Notes/Storage/NotationController.m), [selection](../Sources/Application/AppController.m), [shared identity methods](../Sources/Notes/Model/SynchronizedNoteMixIns.h).

## Search and selection flow

```mermaid
sequenceDiagram
    participant User
    participant App as AppController
    participant Store as NotationController
    participant List as FastListDataSource
    participant Item as NoteObject
    participant View as LinkingEditor
    User->>App: Search field changes
    App->>Store: filterNotesFromString
    Store->>List: Reset or narrow current projection
    loop Each search token
        List->>Item: noteContainsUTF8String
    end
    Store-->>App: Results and preferred prefix match
    App->>App: Select result or clear selection
    App->>View: Copy selected note body and restore selection
```

`filterNotesFromUTF8String:forceUncached:` has four useful phases: decide whether to restart from all notes, filter by tokens, reset cached match pointers where needed, and choose a title-prefix completion. Extending the previous query can reuse its filtered subset and match positions. Shortening, changing its prefix or explicitly refiltering resets the projection.

`noteContainsUTF8String` calls `strstr` on cached lowercase title, body and tag buffers. Each token is an OR across those three fields; successive filtering makes tokens an AND across the note. This is an in-memory scan, not an inverted index or database query. Prefix-parent connections bias completion toward shorter related titles.

`AppController` must distinguish the query the user typed from the completed or selected title now visible in the field. `typedString`, `typedStringIsCached`, `isFilteringFromTyping` and `isCreatingANote` carry that distinction through selection callbacks. `notationListMightChange:`/`notationListDidChange:` bracket UI refreshes; `notationListShouldChange:` prevents a sort from disrupting a table field editor.

Sources: [filter](../Sources/Notes/Storage/NotationController.m), [match predicate](../Sources/Notes/Model/NoteObject.m), [list projection](../Sources/NoteList/FastListDataSource.m), [interaction coordination](../Sources/Application/AppController.m).

## Editing flow

`LinkingEditor` subclasses `NSTextView` and uses AppKit text storage, layout and undo. `shouldChangeTextInRange:replacementString:` computes the affected line region and tells the find helper that text will change. `didChangeText` recalculates links, done-tag styling and heading styling in that region, attempts title completion where appropriate, and then calls the superclass. The resulting text notification reaches `AppController.textDidChange:`, which calls `currentNote.setContentString:`.

`AttributedPlainText` is a category on attributed strings. It detects URLs with `NSDataDetector`, adds extra handling for selected link forms, creates bracket links, normalizes foreign styles and removes attachments. `LinkingEditor_Indentation` contains line shift and indentation behavior. `MultiplePageView` handles the separate printing presentation.

The detector scans a copy of the affected text when a closing bracket follows a URL host or port. A space replaces that delimiter in the copy so each UTF-16 range maps directly to the original text. The [editor walkthrough](walkthrough/08-editor-text-system.md#how-the-code-works) covers link precedence and range handling, checked on 2026-12-17 against the commit `detect URLs followed by a closing square bracket`.

The editor owns an `NSTextFinder` configured against itself and its scroll view. Replacing the displayed note invalidates find state before replacing text storage. Find commands are retargeted to this editor, so menu routing and first-responder behavior matter as much as the text algorithm.

Sources: [editor](../Sources/Editor/LinkingEditor.m), [text transformations](../Sources/Editor/AttributedPlainText.m), [controller notifications](../Sources/Application/AppController.m).

## Persistence pipeline

```mermaid
flowchart LR
    Edit[Note mutation] --> Dirty[Mark dirty and queue note]
    Dirty --> Delay[Pause timer or forced synchronization]
    Delay --> Journal[Append note record to journal]
    Delay --> File[Write individual file when enabled]
    Flush[Full flush boundary] --> Drain[Drain pending changes and synchronize journal]
    Drain --> Freeze[Archive notes and compress]
    Freeze --> Encrypt[Encrypt when enabled]
    Encrypt --> Temp[Write temporary database]
    Temp --> Verify[Read back and verify]
    Verify --> Replace[Replace Notes and Settings]
```

The journal and full snapshot solve different problems. Normal edits are coalesced by `scheduleWriteForNote:`: a delayed selector runs after 2.7 seconds without another change, and a non-resetting 15-second timer bounds the scheduled wait during continuous typing. Actual execution depends on the main run loop. Journal `synchronize` has its own delayed scheduling and calls `fsync`; writing a record and syncing the file are distinct events.

`synchronizeNoteChanges:` writes pending individual files first when enabled, then journal records, clears the unwritten set and schedules list updates. Creation explicitly invokes it immediately; resignation of app activity invokes it as well. The 15-second note timer does not rebuild the entire database.

`flushAllNoteChanges` is the full snapshot boundary used for shutdown, resource replacement, recovery and settings/format changes. It drains pending changes, synchronizes the journal, constructs a `FrozenNotation` and asks the file-manager category to store it. `flushEverything` additionally rotates the journal after a successful snapshot.

The on-disk pieces are:

| File or representation | Contents |
| --- | --- |
| `Notes & Settings` | Outer archive containing `NotationPrefs`, compressed note data and retained deletion metadata |
| Inner notes archive | Secure keyed archive of the notes array, optionally encrypted after compression |
| `Interim Note-Changes` | Compressed, encrypted records for changed notes or deletions; record format depends on the database epoch |
| Individual `.txt`, `.rtf` or `.html` files | Optional interoperable representation maintained alongside the database and journal |
| `Notes & Settings (before security upgrade)` | Copy made before an explicit epoch-5 upgrade |
| `Interim Note-Changes (unverified)` | Journal moved aside when verification prevents complete recovery |

`storeDataAtomicallyInNotesDirectory:...` writes a temporary file beside the destination. Database saves read it back, decrypt/decompress/decode it and compare counts, selected settings and body lengths before replacement. This is a structural sanity check, not a full comparison of every field. `NVExchangeFiles` preserves destination metadata and uses `RENAME_SWAP` where available. Its fallback is a sequence of renames retaining the original until replacement succeeds; that fallback does not provide the same single-operation atomicity as the swap primitive.

Failure handling is uneven and should be read precisely. A failed snapshot returns `NO`, so ordinary termination keeps the journal. Some individual-file or journal write errors are recorded/logged while other work continues; `flushAllNoteChanges` is not an aggregate guarantee that every subordinate write returned success. Auto-save timing and error handling are therefore implementation behavior, not a transactional durability promise.

Sources: [write scheduling and flushing](../Sources/Notes/Storage/NotationController.m), [note file output](../Sources/Notes/Model/NoteObject.m), [snapshot envelope](../Sources/Notes/Storage/FrozenNotation.m), [journal](../Sources/Notes/Storage/WALController.m), [replacement](../Sources/Notes/Storage/NotationFileManager.m), [file primitives](../Sources/Notes/Storage/NVFileReference.c).

## Startup recovery and compatibility

Startup loads the snapshot before initializing journaling. If creating a fresh journal fails, `initializeJournaling` attempts to read the existing journal. `WALRecoveryController` walks records and collects the latest record per UUID. `processRecoveredNotes:` compares log sequence numbers to reconcile updates and deletions with the loaded notes. The confusingly named `youngerThanLogObject:` returns whether the receiver's sequence number is lower than the incoming record's.

Recovered state is flushed before normal operation continues. If a record fails verification, recovery stops at that record; preceding accepted records can still be applied, and the old journal is retired under the unverified filename. The controller then establishes a new journal. If the recovered state could not be snapshotted, the code attempts to carry recovered records into the new journal. Ordinary quit stops monitoring, flushes the database and closes the journal only after a successful flush.

```mermaid
sequenceDiagram
    participant Store as NotationController
    participant DB as Snapshot file
    participant Reader as WALRecoveryController
    participant Writer as WALStorageController

    Store->>DB: Load Notes and Settings
    DB-->>Store: Notes, preferences and stored LSNs
    Store->>Writer: Try to create a fresh journal
    alt Fresh journal created
        Store->>Writer: Install delegate and continue startup
    else Creation fails and existing journal can be opened
        Store->>Reader: Read recoverable records
        loop Read until EOF or rejection
            Reader->>Reader: Verify, decode and deduplicate
        end
        Reader-->>Store: Newest accepted record per UUID and verification status
        opt At least one accepted record
            Store->>Store: Merge updates and deletions by UUID and LSN
            Store->>DB: Attempt full snapshot flush
            DB-->>Store: Success or failure
        end
        alt Verification rejected a record
            Store->>Reader: Retire journal as unverified, schedule warning
        else No verification rejection
            Store->>Reader: Destroy old journal
        end
        Store->>Writer: Create replacement journal
        opt Accepted records exist and snapshot flush failed
            Store->>Writer: Attempt to write recovered records into new journal
        end
        Store->>Writer: Install delegate and continue startup
    end
```

The recovery branch requires a usable reader. Failure to open it, retire/remove the old journal or create the replacement aborts journal initialization. Carrying records forward after a failed snapshot is an attempted fallback, not an atomic transaction spanning the two files. For one UUID, a snapshot at LSN 4 followed by edits at 5 and 6 and a deletion at 7 recovers the deletion; records rejected by verification do not enter that comparison.

Compatibility is encoded in archive class names, key names, epoch values, historical date representations, note identities and legacy crypto. [NVArchive.h](../Sources/Support/NVArchive.h) centralizes secure keyed decoding and tightly located legacy decoding helpers. Very old positional note archives are only accepted along the pre-keyed-epoch path. Relocating source files is safe only if serialized class identities and explicit target membership remain intact.

New databases select epoch 5. Previously opened formats target the last compatible epoch, 4, until the explicit upgrade operation. Older migrations still repair encodings, dates and attributes. Retained service-account/note metadata supports round-trip compatibility; names such as `SynchronizedNote` do not imply a currently running remote synchronization engine.

Sources: [load and recovery](../Sources/Notes/Storage/NotationController.m), [record reader](../Sources/Notes/Storage/WALController.m), [archive policy](../Sources/Notes/Storage/FrozenNotation.m), [epoch policy](../Sources/Notes/Storage/NotationPrefs.m), [fixtures](../Tests/Fixtures/README.md).

## Encryption boundaries

`NotationPrefs` derives and holds the master key, manages the Keychain item and chooses format policy. `NSData_transformations` provides PBKDF2, purpose-specific subkeys, AES-256-CBC, HMAC-SHA256, constant-time tag comparison and compression utilities. Current encrypted snapshots use encrypt-then-MAC: a tag covers the IV and ciphertext and is checked before decryption. Authenticated journal tags cover record lengths, IV and ciphertext.

Passphrases newly set in the upgraded format use PBKDF2-HMAC-SHA256; compatible databases use the older SHA-1 derivation policy. Upgrading an existing database does not magically rederive its original passphrase key: the recorded derivation parameter remains necessary until a passphrase is set again. Encryption and authentication subkeys for the newer data format are separated by purpose.

The outer archive includes preferences and deletion metadata outside the encrypted note payload. Encryption should not be described as covering every byte or piece of metadata in the folder. With encryption disabled, `WALSessionKey` returns a built-in constant, so the journal's encrypted encoding is not a confidentiality boundary. Secure coding validates archive classes; it is separate from cryptographic authentication.

[TemporaryFileCachePreparer](../Sources/Integrations/TemporaryFileCachePreparer.m) manages plaintext exposure for external editors. A serial dispatch queue orders RAM-disk mount and detach operations; completions return to the main queue. Release during preparation abandons pending editing requests and detaches a completed mount. Normal protected mode accepts up to 8 MiB of UTF-8 note text and creates a 20 MiB HFS RAM disk with private directory permissions. The hidden `UseInsecureTempEditing` preference bypasses this mode. Editor-owned backup files are outside this lifecycle.

Sources: [NotationPrefs](../Sources/Notes/Storage/NotationPrefs.m), [crypto helpers](../Sources/Notes/Storage/Crypto/NSData_transformations.m), [journal framing](../Sources/Notes/Storage/WALController.h), [editing-space implementation](../Sources/Integrations/TemporaryFileCachePreparer.m).

## Individual file reconciliation

`NotationDirectoryManager` installs an FSEvents stream on the main dispatch queue, with one-second event latency and root-change tracking. Events schedule a directory scan; they are hints to reconcile state rather than authoritative per-note edits.

The scan gathers filenames, sizes, file identities and content/attribute modification times. Reconciliation sorts both sides by filename, updates matched notes and collects apparent additions and removals. Further passes match file identities and content to recognize renames. Per-volume tracking in `DiskUUIDEntry` and the note's per-disk metadata helps interpret file identity across volumes.

For changed files, `modifyNoteIfNecessary:usingCatalogEntry:` checks the unwritten set. With pending local changes, NV favors its in-memory version. Otherwise it imports the file into the existing note and refreshes the visible body. Missing files enter `DeletionManager`, which can prompt to remove or restore them. No text merge or distributed conflict-resolution algorithm is present.

`NVFileReference` stores volume identity, inode and path and checks identity when resolving or opening a file. Some method names still use `FSRef` or `alias`, although this compatibility layer uses modern file primitives and URL bookmarks. Filename equality, file identity and note UUID are three distinct concepts.

Sources: [reconciliation](../Sources/Notes/Storage/NotationDirectoryManager.m), [reference implementation](../Sources/Notes/Storage/NVFileReference.c), [file utilities](../Sources/Notes/Storage/NSFileManager_NV.m), [disk identities](../Sources/Notes/Model/DiskUUIDEntry.m).

## Integration boundaries

`AppController_Importing` handles Services/pasteboard conversion and `nv` URLs. `AlienNoteImporter` converts external formats into normalized `NoteObject` instances; `ExporterManager` selects destination and format before asking notes to produce output. `URLGetter` uses an ephemeral `NSURLSession`, receives callbacks on the main operation queue, displays progress and removes its temporary download after import.

Export format names and filename extensions need separate inspection: `WordXMLFormat` maps to a `.docx` suffix in `NotationPrefs`, but `NoteObject.exportToDirectoryRef:...` requests `NSWordMLTextDocumentType`. The source should therefore be described as using the WordML writer, without inferring its output packaging from the filename suffix.

`ExternalEditorListController` discovers installed editors, tracks defaults and checks per-note eligibility. `ODBEditor` either opens a note file directly or writes a temporary UTF-8 copy and sends an Apple event containing the ODB callback information. A path-keyed session map retains callback context and a non-retained note client. Save callbacks re-enter `NoteObject`, update its existing content and trigger the normal dirty path; close callbacks remove temporary files and release unused editing space. Deletion or collection closure must abort these sessions before note objects disappear.

The app's custom AppleScript surface is the `search` command in [Notation.sdef](../Resources/Notation.sdef), implemented by [SearchCommand](../Sources/Editor/SearchCommand.m). System URL/document registration, Services and Apple-event automation are declared in [Info.plist](../Configuration/Info.plist) and [entitlements](../Configuration/Notation.entitlements).

## Preferences appearance and execution model

`GlobalPrefs` observes settings by setter selector. A setter stores its value and invokes `settingChangedForSelectorString:` on registered targets, excluding the original sender; a self-sender suppresses callbacks. This is a custom observer system rather than general KVO. `NotationPrefs` uses its delegate and `NotationPrefsDidChangeNotification` for database settings. Some settings, such as body font, bridge both scopes.

`PrefsWindowController` manages the Settings window and its panes. `NotationPrefsViewController` coordinates storage/security changes, including staged confirmation flows; `InvocationRecorder` captures a deferred invocation needed after a format change. `SecureTextEntryManager`, `NVShortcutRecorder`, `NVHotKey` and passphrase controllers provide focused platform behavior.

AppKit owns the shared Fonts panel, its rows and the selection. When the panel exposes a source-list outline, `PrefsWindowController` keeps a weak reference to it and selects the inset style for native selection contrast. It observes scrolling and list frame changes to style reused group headings. Other panel layouts keep their AppKit presentation. The [body font walkthrough](walkthrough/17-preferences-and-callbacks.md#body-font) traces this path, reviewed on 2026-12-17 against the commit `improve Fonts panel contrast and section headings`.

Most note mutation, filtering, serialization and filesystem reconciliation runs on the AppKit main thread/run loop. Timers and `performSelector:withObject:afterDelay:` coalesce work rather than making it concurrent. Explicit exceptions include volume mounting at launch, RAM-disk preparation/teardown and platform asynchronous download/application-launch APIs. This makes callback order, reentrancy and main-thread work duration significant implementation constraints.

Appearance changes rebuild derived colors and attributed caches. Layout spans nib geometry, `NVSplitView`, `AppController` and editor text-container insets. `horizontalLayout == YES` means the panes are side by side; this historical name should not be interpreted as the split divider's orientation.

Sources: [GlobalPrefs](../Sources/Application/GlobalPrefs.m), [Settings](../Sources/Preferences/PrefsWindowController.m), [storage/security UI](../Sources/Preferences/NotationPrefsViewController.m), [AppController](../Sources/Application/AppController.m).

The walkthrough includes a [concrete preference callback sequence](walkthrough/17-preferences-and-callbacks.md#how-the-code-works) and an [external-editor lifetime diagram](walkthrough/16-external-editors.md#how-the-code-works).

## Verification and maintenance map

| Layer | Entry point | What it exercises |
| --- | --- | --- |
| Compatibility units | [Compatibility project](../Tests/Compatibility.xcodeproj/project.pbxproj), [extract_units.py](../Tests/Tools/extract_units.py) | Selected production code and extracted units, including legacy algorithms and helpers |
| Native integration | [NativeIntegration project](../Tests/NativeIntegration.xcodeproj/project.pbxproj), [NativeStorageTests](../Tests/Notes/Storage/NativeStorageTests.m) | Actual app source membership excluding `main.m`, storage/recovery, links, activation and resources |
| GUI acceptance | [IsolatedLaunch.m](../Tests/Tools/IsolatedLaunch.m), [build_and_run.sh](../script/build_and_run.sh) | Isolated app lifecycle, actual views, layout, menus, external editing and reopen behavior |
| Build policy | [test_build_policy.py](../Tests/Build/test_build_policy.py) | Project/build configuration rules |
| Deprecations and analysis | [check_deprecations.sh](../script/check_deprecations.sh), [check_analyzer.sh](../script/check_analyzer.sh) | API allowlist and Clang analyzer findings |

[Makefile](../Makefile) supplies debug, release, test, deprecations and analyze entry points. Both app configurations copy their runnable result to the same `build/Notational Velocity.app`; targets are serialized. Generated outputs live under `build`, which is disposable. Test project generators must be updated/regenerated when source membership changes; adding a source file to a directory is insufficient.

The [test prefix](../Tests/Support/Test_Prefix.pch) redirects generic-password operations at compile time in XCTest and the separate GUI acceptance build. [TestKeychain](../Tests/Support/TestKeychain.m) stores data by service and account in memory for native tests or in the private run directory for GUI reopen. [The import check](../Tests/Tools/check_keychain.py) rejects linked test binaries with direct Keychain item imports before execution. The [test walkthrough](walkthrough/20-tests-and-verification.md#keychain-isolation) covers the boundary, reviewed on 2026-12-17 against the commit `isolate automated tests from the macOS Keychain`.

[NativeQuitTests](../Tests/Application/NativeQuitTests.m) captures flush-before-journal-removal ordering. [NativeLinkRoutingTests](../Tests/Application/NativeLinkRoutingTests.m) captures UUID routing after rename. [EditingSpaceTests](../Tests/Integrations/EditingSpaceTests.m) covers preparation/release races. [fixture provenance](../Tests/Fixtures/README.md) explains the independent historical inputs used by compatibility checks. These are useful contracts to read alongside the implementation; a test name is not evidence of a fresh passing run.

[NVLog.h](../Sources/Support/NVLog.h) defines the `net.notational.velocity` logging subsystem and area categories. Dynamic note content and paths normally remain private in unified logs; the README records a caveat for shell-launched test processes. Use these categories to observe a flow without adding ad hoc logging of note contents.

For changes, follow the behavior across boundaries: a new edit route needs model/cache/undo effects; a new preference needs propagation and persistence scope; a storage change needs journal and historical fixture checks; and a UI change needs both resource wiring and programmatic setup reviewed. The [walkthrough](code-walkthrough.md) follows those dependencies in learning order. The [documentation maintenance guide](walkthrough/maintenance.md) maps changed areas to chapters and explains how to update their source baselines.

