# Notational Velocity code walkthrough

This is a chapter-by-chapter explanation for understanding the application from startup to shutdown. Follow one note, `Trip checklist`, through searching, creation, editing, persistence and integration with other apps. The order introduces the state owners before the algorithms that operate on their state, then returns to startup once recovery and compatibility are understandable.

The reference revision is `8abf20a`, reviewed on 2026-10-11. Begin with the [user behavior design](user-behavior-design.md), keep the [architecture map](architecture.md) nearby, then work through the linked chapters below. File links are repository-relative and symbols identify the relevant portions of long files. Sources need not be read top to bottom; several files contain successive parts of the same event flow.

## Reading route

| Chapters | Subject | Result of this pass |
| --- | --- | --- |
| 1–4 | Build, AppKit composition, launch and state owners | Explain where the objects come from and which object owns each state |
| 5–8 | Search, selection, creation and editing | Trace a keystroke from a control into a note |
| 9–12 | Organization, saving, file operations and recovery | Trace a note from memory to disk and back after interruption |
| 13–16 | Security, folder monitoring, import/export and external editors | Explain alternate entry paths and their constraints |
| 17–20 | Settings, window lifecycle, shutdown and verification | Connect cross-cutting behavior and locate the right checks |

For each chapter, read in the listed order, follow the trace, and compare the checkpoint with its expected explanation before moving on. Suggested breakpoint symbols are optional; the source reading itself requires no app launch. Runtime exploration should use the repository's isolated development launcher and disposable notes rather than a personal collection.

## Vocabulary needed for this code

- An Objective-C **selector**, such as `setContentString:`, names a message/method. Colons indicate arguments. `@selector(...)` lets menus, timers and observers refer to that method.
- An **outlet** connects a field in code to an object instantiated by a nib. An **action** is a method invoked by a control or menu. A menu target of First Responder is resolved through AppKit's responder chain.
- A **delegate** receives callbacks that let another object coordinate or customize behavior. Here notes delegate to `NotationController`, which delegates UI changes to `AppController`.
- A **category**, such as `NotationController (NotationFileManager)`, adds methods to an existing class. It does not construct a separate manager object.
- A **run-loop delay** postpones work on the UI thread. `performSelector:withObject:afterDelay:` is not a background worker.
- **WAL** means write-ahead log, called the change journal in the UI. **LSN** is a log sequence number used to order versions of the same note. **Epoch** is the app's stored-format compatibility version.

## Chapters

Each chapter is a separate source-linked document, with a code trace, checkpoint answer and navigation to adjacent chapters. The [maintenance guide](walkthrough/maintenance.md) maps implementation changes to the documents that need review.

| Chapter | What it explains |
| --- | --- |
| [01 — Establish the executable and build inputs](walkthrough/01-build-and-entry-points.md) | Connect the executable, Xcode source list and resource declarations before tracing application events. |
| [02 — Let AppKit construct the application](walkthrough/02-appkit-composition.md) | Follow nib construction into a usable window, including the barrier that waits for related views. |
| [03 — Follow launch into an active collection](walkthrough/03-launch-and-collection.md) | Follow folder resolution, collection construction and deferred events into the first usable notes collection. |
| [04 — Inventory the state before following events](walkthrough/04-state-and-identity.md) | Separate authoritative objects from views, caches and identity mechanisms. |
| [05 — Trace a search keystroke](walkthrough/05-search-keystroke.md) | Trace incremental collection search and distinguish matching from title completion. |
| [06 — Follow selection into the editor](walkthrough/06-selection-and-editor.md) | Follow a selected note into the text view while keeping the original query and selection stable. |
| [07 — Create and mutate the example note](walkthrough/07-creation-and-mutation.md) | Trace creation and the setter contracts that connect body, title and tag changes to the rest of the app. |
| [08 — Read the editor as a text system extension](walkthrough/08-editor-text-system.md) | Understand how LinkingEditor extends AppKit's editing, link, find and undo behavior. |
| [09 — Add tags bookmarks and deletion](walkthrough/09-tags-bookmarks-and-deletion.md) | Connect tags and bookmarks to identity, then follow deletion through its dependent resources. |
| [10 — Trace automatic writes and full snapshots](walkthrough/10-automatic-saving-and-snapshots.md) | Separate in-memory updates, scheduled note writes, journal synchronization and full database snapshots. |
| [11 — Descend into file identity and replacement](walkthrough/11-file-identity-and-replacement.md) | Descend from snapshot saving into file verification, identity and replacement failure paths. |
| [12 — Replay a journal after interruption](walkthrough/12-journal-recovery.md) | Read journal records as ordered versions of notes and deletions, then reconnect recovery to startup. |
| [13 — Separate format compatibility from encryption policy](walkthrough/13-compatibility-and-encryption.md) | Track format epochs, key derivation and decoding as distinct compatibility boundaries. |
| [14 — Reconcile edits made outside the app](walkthrough/14-external-file-reconciliation.md) | Explain how folder monitoring discovers changes while preserving note identity and pending local edits. |
| [15 — Follow all capture and export entry points](walkthrough/15-capture-and-export.md) | Follow the app's many input routes into note creation and its output routes into file encoding. |
| [16 — Cross the external editor boundary](walkthrough/16-external-editors.md) | Compare direct-file editing with ODB sessions, including their save, close and temporary-space lifetimes. |
| [17 — Trace a preference through the application](walkthrough/17-preferences-and-callbacks.md) | Trace a concrete global setting from its control to defaults and a live editor update, then compare database settings. |
| [18 — Explain window layout and desktop activation](walkthrough/18-layout-and-activation.md) | Connect window geometry, responder focus, desktop presence and asynchronous activation. |
| [19 — Close the loop with switching and shutdown](walkthrough/19-switching-and-shutdown.md) | Finish the lifecycle by distinguishing resignation, collection replacement and termination. |
| [20 — Use the tests as executable explanations](walkthrough/20-tests-and-verification.md) | Use the repository's test layers as evidence for specific boundaries and as a guide for future changes. |

## Capstone traces

After the chapters, explain these traces without searching for a new architectural concept:

| Scenario | Expected route to reconstruct |
| --- | --- |
| Type a title and create a note | Nib action → `fieldAction:` → `createNoteIfNecessary` → `addNewNote:` → selection/editor update |
| Edit and later search the body | Text system → `didChangeText` → controller notification → note body/cache invalidation → cache refresh → filter predicate |
| Save and recover | Dirty scheduling → note/journal write → full snapshot boundary → interrupted-session journal replay by UUID/LSN |
| Rename and follow links | Title/filename update → prefix/bookmark UI update; identity URL resolves UUID, bracket link searches text |
| Save from an external editor | Direct-file path → FSEvents reconciliation, or ODB callback → existing note mutation → normal persistence |
| Change storage or encryption | Settings action → per-database preference → monitoring/journal/snapshot transition → updated UI |
| Quit and reopen | State capture → stop resources → flush/retain-or-remove journal → load/recover → restore interaction state |

A complete explanation should name the entry event, state owner, model mutation, derived caches, persistence boundary and callback that makes the result visible. That sequence is also a practical method for locating the implementation of the next feature.
