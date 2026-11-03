# Maintaining the application guides

These guides describe the implementation, so they can drift when the app changes. Splitting the walkthrough limits the amount that needs review, but does not make the prose or diagrams update automatically. The source baseline and review date in each document identify the evidence behind it; they are not a promise that later revisions behave identically.

[Walkthrough index](../code-walkthrough.md) · [User behavior](../user-behavior-design.md) · [Architecture](../architecture.md)

## Keep one purpose per document

| Document | Maintain here |
| --- | --- |
| User behavior design | Observable actions, selection/focus states, defaults, limits and failure behavior |
| Architecture | Ownership, representations, invariants, persistence boundaries and cross-component flows |
| Walkthrough chapters | Ordered source entry points, worked explanations, checkpoint answers and relevant tests |
| Walkthrough index | Reading order, vocabulary and links; avoid copying chapter explanations into it |

Keep diagrams as editable Mermaid beside the explanation they illustrate. Update prose and diagram together when a branch, ordering constraint, state owner or lifetime changes. Link to an existing diagram from other chapters instead of maintaining another copy. A Markdown viewer with Mermaid support is needed to render the diagrams; their source remains readable in other viewers.

## Find the affected chapters

This is a starting map, not an exhaustive dependency graph. Follow callers, callbacks, resource connections and tests when a change crosses a row.

| Changed area | Walkthrough review | Companion sections to review |
| --- | --- | --- |
| Build settings, source membership, Info.plist, nib composition | [01](01-build-and-entry-points.md), [02](02-appkit-composition.md), [20](20-tests-and-verification.md) | Architecture: Build and composition; Verification and maintenance map |
| Launch, folder resolution, deferred URLs, collection installation | [03](03-launch-and-collection.md), [15](15-capture-and-export.md), [19](19-switching-and-shutdown.md) | Architecture: Runtime map; behavior: storage and capture |
| Note fields, UUIDs, ownership, caches, setters | [04](04-state-and-identity.md), [06](06-selection-and-editor.md), [07](07-creation-and-mutation.md), [10](10-automatic-saving-and-snapshots.md) | Architecture: State representations and invariants, Editing flow |
| Query parsing, completion, field/table selection | [05](05-search-keystroke.md), [06](06-selection-and-editor.md), [07](07-creation-and-mutation.md) | Behavior: Main window and selection states, Search and creation; architecture: Search and selection flow |
| Text editing, find, links, indentation, undo | [08](08-editor-text-system.md), [15](15-capture-and-export.md) | Behavior: Writing and finding within a note, Links and capture; architecture: Editing flow |
| Tags, bookmarks, deletion | [09](09-tags-bookmarks-and-deletion.md), [12](12-journal-recovery.md) | Behavior: Organizing notes; architecture: identity and recovery |
| Write scheduling, file replacement, journal recovery | [10](10-automatic-saving-and-snapshots.md), [11](11-file-identity-and-replacement.md), [12](12-journal-recovery.md), [19](19-switching-and-shutdown.md) | Architecture: Persistence pipeline, Startup recovery and compatibility; behavior: automatic saving and recovery |
| Epochs, archive keys, crypto, legacy fixtures | [12](12-journal-recovery.md), [13](13-compatibility-and-encryption.md), [20](20-tests-and-verification.md) | Architecture: Startup recovery and compatibility, Encryption boundaries; behavior: encryption and compatibility |
| Folder monitoring, file identity, external deletions | [11](11-file-identity-and-replacement.md), [14](14-external-file-reconciliation.md), [16](16-external-editors.md) | Architecture: Individual file reconciliation; behavior: storage and external editing |
| Import, export, URLs, Services, AppleScript | [15](15-capture-and-export.md), [03](03-launch-and-collection.md) | Behavior: Links and capture, Import/export; architecture: Integration boundaries |
| ODB callbacks, direct editor eligibility, temporary space | [16](16-external-editors.md), [19](19-switching-and-shutdown.md) | Architecture: Integration boundaries, Encryption boundaries; behavior: external editors |
| Preference setters, observers, scope or defaults | [17](17-preferences-and-callbacks.md), plus the chapter for the affected feature | Architecture: Preferences, appearance and execution model; behavior: the affected setting |
| Window layout, appearance, focus, hotkeys, desktop presence | [02](02-appkit-composition.md), [18](18-layout-and-activation.md), [19](19-switching-and-shutdown.md) | Behavior: Window, appearance and desktop presence; architecture: execution model |
| Test generators, fixtures, launch/verification commands | [01](01-build-and-entry-points.md), [20](20-tests-and-verification.md) | Architecture: Verification and maintenance map; repository README |

## Review documentation with the code change

1. Identify the affected documents using the map and their source links. Compare the changed source with the document's recorded baseline.
2. Retrace the entry event through the state owner, mutation, derived state, persistence and UI callback. Check both the successful path and any changed failure or cleanup path.
3. Update the explanation, diagram, example and checkpoint answer in the same change as the implementation. Remove claims about behavior that no longer exists.
4. Check file links, heading links, chapter navigation, symbol names, Markdown fences and Mermaid rendering. Keep source references at file-and-symbol granularity; line numbers become stale after unrelated edits.
5. Use the relevant test layer from [chapter 20](20-tests-and-verification.md) to verify changed behavior. Structural documentation checks cannot establish runtime ordering, focus behavior, recovery guarantees or resource cleanup.
6. Advance the source baseline and review date only for documents actually reviewed. If the implementation is still uncommitted, label the review as the base revision plus the named pending change, then replace that note with its source commit after it exists. Do not mark all chapters current because one feature was reviewed.

From the repository root, these read-only commands help scope a review:

```sh
git diff --name-only 8abf20a -- Sources Vendor Resources Configuration Tests script Makefile Notation.xcodeproj
git diff 8abf20a -- Sources/Application/AppController.m
rg --no-config -n 'controlTextDidChange:|filterNotesFromString:' docs
git diff --check
```

Replace the example baseline with the one in the chapter under review. The first two commands also include uncommitted tracked changes; inspect newly added files separately. Whitespace checks and searches are aids, not a semantic documentation test.

## Preserve a useful record

Maintain the guides as explanations of the current implementation and use Git history for earlier versions. Preserve chapter filenames when their subject remains the same so existing links keep working. If a chapter is moved or split, update the index, adjacent navigation and incoming links in the same change.

The highest drift risks are duplicated numeric limits and defaults, asynchronous event ordering, cleanup conditions, and claims about what a failure preserves. Recheck those explicitly when their implementation changes. If a mismatch is known but a full review has not happened, put a specific stale-section note in that document rather than silently advancing its review date.

No automatic documentation freshness check or CI integration is installed by these guides. Broken links and removed symbols can be checked mechanically; a method that still exists but now behaves differently requires source review and appropriate tests.
