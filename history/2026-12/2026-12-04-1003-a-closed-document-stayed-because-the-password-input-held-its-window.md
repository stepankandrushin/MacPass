# A closed document stayed in memory because the password input held its window controller

This follows next-prompts/2026-12-04-0917-free-a-closed-document-in-macpass.md and
2026-12-04-0917-still-no-live-merge-and-a-closed-kdb-stays-in-memory.md. On a3, KP24.05.2021.kdb was closed but
stayed in memory with its window controller, window, metadata and groups. The cause is a retain cycle that every
encrypted document has, and it is fixed in the repo with a test. Nothing was released, and a3 was not touched.

## The cycle

`-[MPDocumentWindowController showPasswordInputWithMessage:]` hands MPPasswordInputController a completion block that
used `self.document`. The password input copies the block into its `completionHandler` property and keeps it, and the
window controller keeps the password input in `passwordInputController`. So:

window controller → password input → completion block → window controller

Nothing breaks the cycle at close. Every document window that has shown the password input stays after its close,
together with its views. Once the database is unlocked, the window also holds the document:

- MPOutlineViewController binds its tree controller's content to the document's `tree`, and a binding retains the
  object it is bound to. So the document stays, still holding its composite key, since a close does not lock.
- The tree controller's NSTreeControllerTreeNode objects still hold the groups, and the groups hold their entries.
  `-[MPDocument close]` sets the tree to nil, so the KPKTree itself is freed.
- MPOutlineViewController's `databaseNameWrapper` binding holds the KPKMetaData as `_retainedController`.

That is exactly what a3 showed: 2 MPDocument, 2 MPDocumentWindowController and 2 KPKMetaData against 1 KPKTree, with
plain KPKGroup held only by tree nodes. The block now captures the window controller weakly. With that change the
document, window controller, window, metadata, groups and entries are all freed after the close.

On a3 the leaks trace showed the closed document "still in `_documents`". That was a stale slot: the tests here saw the
same pointer in MPDocumentController's `_documents` storage while the array's count was 0 and `documents` no longer
held it. The close did finish, so Auto-Type did not search the closed document at all.

Closing by the tab's button, by Cmd-W and by File → Close all go through `-[NSWindow performClose:]` and the same
`-[NSWindowController _windowDidClose]`. The test uses `performClose:`. Neither a closed document with unsaved changes
nor the GUI was tried separately, since the cycle does not depend on either. KeePass 1 and 2 files behave alike.

## Why the tests saw nothing at first

The first test failed even for a document without a window. The reason was that **in a test run the main queue never
drained.** On a1 the test host loads the external plugin AutotypeURL.mpplugin. `-[MPPluginHost _loadPlugins]` runs in a
main-queue block and checks the plugin's signature with `[NSTask waitUntilExit]`, which spins a nested run loop. XCTest
started the whole suite in that run loop, inside the block. AppKit's Open Recent update, an NSBlockOperation on the
main operation queue, then held every opened document until the suite ended. The comment in MPTestDocument.m, "which a
test does not drain", was this. `-[MPPluginHost _didUpdateAvailablePlugins:]` now loads no plugins in a test run
(`NSApp.isRunningTests`), and the new `testTheMainQueueRunsDuringATest` guards that. The 9 tests of MPTestDocument still
pass with the main queue draining.

## Things the test runs changed on a1, and their fixes

- The first run's test host reopened ~/cloud/pass.kdbx, locked, from a1's recent documents. It was not unlocked or
  written: the date stayed 2026-12-01 23:28 and the size 682910. The scheme's test action now passes
  `-ReopenLastDatabaseOnLaunch NO`.
- The Debug test host has the release's bundle ID, io.github.stepankandrushin.MacPass, so opening the test databases
  filled a1's Open Recent list. Its 10 places were all temporary files, and the older entries are gone. pass.kdbx had
  been the first, as the first run showed, and no backup exists (Time Machine has no destination). A one-off test
  emptied the list and noted ~/cloud/pass.kdbx, so the list now holds pass.kdbx alone and a launch reopens it as
  before. MPDocumentController now skips `noteNewRecentDocument:` and `noteNewRecentDocumentURL:` in a test run. With
  that, a whole run of the suite left the list's file unchanged (same mtime and SHA-1).

## Tests

The new MacPassTests/MPTestDocumentClose.m opens copies of Test_Password_1234.kdb and .kdbx through
NSDocumentController and unlocks them. It puts one in a tab beside the other, closes it with `performClose:`, and checks
through weak references that its document, window controller, window, metadata, a group and an entry are gone. The
tests:

- `testClosingAnUnlockedKdbTabFreesItsDocumentAndNodes`: a3's case
- `testClosingAnUnlockedKdbxTabFreesItsDocumentAndNodes`
- `testClosingALockedWindowFreesItsWindowController`
- `testTheMainQueueRunsDuringATest`

Without the fix, the three close tests fail with 14 failures. With it, `scripts/build-local.sh test` on a1 ran 44 tests
with 7 failures, in the old 5 tests: MPDatabaseLoading testLoadVersion1 and testVersion1WrongPassword, MPDatabaseSearch
testSearch, MPTestAutotypeDelay testDelayExecution and MPTestPluginVersion testVersionCompare. MPTestKeyMapper passed
this time.

The test host does not quit after the suite, on the unchanged code as well, and xcodebuild starts it again when it is
killed. A runner script in /tmp/mp-work waited for the suite's last line, then stopped xcodebuild and the host by its
path, as on 2026-11-05.

## Still to come

- a3 runs 0.8.3.7, so KP24.05.2021.kdb's entries stay in its memory until MacPass quits, and every encrypted document
  closed there leaves its window behind. The fix reaches a3 with a release:
  next-prompts/2026-12-04-1003-release-the-closed-document-fix.md, not on the schedule.
- The 2026-12-11 timer check (next-prompts/2026-12-04-0917-check-macpass-timers-after-a-live-merge.md) still expects the
  leftover on a3 if no release has happened by then.
