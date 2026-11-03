# 19 — Close the loop with switching and shutdown

Finish the lifecycle by distinguishing resignation, collection replacement and termination.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 18](18-layout-and-activation.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 20](20-tests-and-verification.md)

## Source route

**Read in order:** `setNotationController:`, `applicationWillResignActive:`, `windowWillClose:` and `applicationWillTerminate:` in [AppController.m](../../Sources/Application/AppController.m); `closeAllResources` in [NotationController.m](../../Sources/Notes/Storage/NotationController.m); termination/release handling in [ODBEditor.m](../../Vendor/ODBEditor/ODBEditor.m) and [TemporaryFileCachePreparer.m](../../Sources/Integrations/TemporaryFileCachePreparer.m).

## How the code works

There are three different boundaries. Resigning activity synchronizes pending note changes. Replacing the collection closes monitoring and editing resources and installs a new owner graph. Termination saves meaningful selection, query, bookmarks and layout, closes windows, stops monitoring, flushes the database and removes the journal only after success.

The external-editor observer also releases its temporary space during termination. This is a separate lifecycle obligation from persistence. A failed final database flush leaves the journal for startup recovery; it does not produce a success result merely because the app is exiting.

Now return to [chapter 3's launch sequence](03-launch-and-collection.md). Its snapshot loading, journal recovery, preferences and state restoration should all have concrete meanings.

## Checkpoint

Explain which data makes a note recoverable and which preferences make the window reopen in a familiar state. Explain why the journal must outlive a failed final flush.

**Expected explanation:** Note content is recovered from the snapshot plus accepted journal records. Query, selection, bookmarks and layout reconstruct the surrounding interaction state. A failed final snapshot must leave the journal available for the next launch; otherwise edits recorded only there would lose their recovery path. Temporary editor resources have a separate cleanup obligation and are not substitutes for persisted note data.

**Read alongside:** [NativeQuitTests](../../Tests/Application/NativeQuitTests.m).

---

[Previous: 18](18-layout-and-activation.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 20](20-tests-and-verification.md)
