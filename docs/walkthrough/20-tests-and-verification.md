# 20 — Use the tests as executable explanations

Use the repository's test layers as evidence for specific boundaries and as a guide for future changes.

Source baseline: the commit `isolate automated tests from the macOS Keychain`. Last checked against source: 2026-12-17. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 19](19-switching-and-shutdown.md) · [Walkthrough index](../code-walkthrough.md)

## Source route

**Read in order:** [test.sh](../../script/test.sh), [test_native.sh](../../script/test_native.sh), [bootstrap_test_project.py](../../Tests/Tools/bootstrap_test_project.py), [create_integration_project.py](../../Tests/Tools/create_integration_project.py), [extract_units.py](../../Tests/Tools/extract_units.py), [test_build_policy.py](../../Tests/Build/test_build_policy.py), [IsolatedLaunch.m](../../Tests/Tools/IsolatedLaunch.m).

## How the code works

The compatibility suite combines selected production sources with extracted units. The native integration generator reads the application's source list and excludes `main.m`, then adds integration tests. The GUI driver runs inside an isolated app and checks behavior involving actual windows, menus, first responders, external editors and reopening. These layers answer different questions; an extracted helper test cannot establish correct nib wiring or activation behavior.

Use [Fixtures/README](../../Tests/Fixtures/README.md) to understand why fixed legacy inputs are useful beyond round-tripping the current encoder. Use [CompiledNib](../../Tests/Support/CompiledNib.m) and resource tests for localized object wiring, and [AcceptanceEditorSession](../../Tests/Support/AcceptanceEditorSession.m) for cleanup ownership in GUI tests.

For the [body font setting](17-preferences-and-callbacks.md#body-font), a nib test can check the Set… button. The family list belongs to AppKit and appears at runtime. On macOS 26 and later, `CheckBodyFontPanel` opens the panel, checks its selection style, scrolls to exercise reused headings and captures both appearances.

For a runtime tour, the existing entry points are `make debug`, `make test`, and `./script/build_and_run.sh --verify`. The GUI acceptance run needs an unlocked desktop and interacts with external editing and system UI state. See the README for build isolation, logging and verification details. These commands are a reading/exploration plan, not a report of a new test run.

## Keychain isolation

Both XCTest projects and the GUI acceptance app compile with [Test_Prefix.pch](../../Tests/Support/Test_Prefix.pch). It redirects the four `SecItem` operations used by [NotationPrefs](../../Sources/Notes/Storage/NotationPrefs.m) and [BlorPasswordRetriever](../../Sources/Interchange/BlorPasswordRetriever.m). The app still constructs each query, tries an update before adding a missing item and requests deletion even when setting a passphrase with `inKeychain:NO`. [TestKeychain.m](../../Tests/Support/TestKeychain.m) implements the generic-password operations these callers need. An unavailable store returns an error without a system fallback.

In [NativeStorageTests](../../Tests/Notes/Storage/NativeStorageTests.m), `testEncryptionKeychainUsesNewDatabaseIdentity` checks creation, verification, replacement and deletion across two database accounts. `testLegacyPasswordLookupUsesTheLegacyServiceAndPath` checks that the legacy importer selects the correct service for a path. Teardown clears the in-memory store.

[The GUI runner](../../script/build_and_run.sh) builds a separate executable for `--verify`. Its first launch saves the synthetic password in `test-keychain.plist` under the unique run directory. During the second launch, [FrozenNotation](../../Sources/Notes/Storage/FrozenNotation.m) loads the password to decrypt the collection before the GUI checks start. `RunReopenAcceptance` checks the database identity and deletes the item. The runner also removes the file on exit. The test covers the app's encryption and password preferences without exercising macOS access controls or prompts.

Each XCTest build runs [check_keychain.py](../../Tests/Tools/check_keychain.py) on the linked bundle. The GUI and external-editor runners check their binaries before launch. Direct imports of `SecItem` or `SecKeychain` functions fail verification.

## Checkpoint

Choose the narrowest existing test layer for a search helper change, a journal-format change, a menu action change and an external-editor cleanup change. Explain which additional boundary each broader layer would cover.

**Expected explanation:** A pure search helper can be explained by a focused compatibility test. Journal changes need storage and recovery coverage, including fixed legacy fixtures. A menu action requires resource/responder integration beyond the helper it eventually calls. External-editor cleanup needs lifecycle tests, and actual process/window behavior needs the isolated GUI driver. Passing a narrow test establishes only the boundary exercised by that test.

---

[Previous: 19](19-switching-and-shutdown.md) · [Walkthrough index](../code-walkthrough.md)
