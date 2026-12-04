# Release 0.8.3.8 frees closed documents, on a1, a3 and pro

This follows next-prompts/2026-12-04-1003-release-the-closed-document-fix.md. The fix of
2026-12-04-1003-a-closed-document-stayed-because-the-password-input-held-its-window.md is released as 0.8.3.8 (build
27280) and runs on all three Macs. a3's leftover KP24.05.2021.kdb is gone, and a test on a1 with the release shows a
closed tab freeing its document.

## The release

main (5d09a4d1, six commits after 0.8.3.7) was pushed to the fork, and `scripts/release.sh 0.8.3.8` ran on a1 under
gui-run with /opt/homebrew/bin on the PATH. It went through in one run: build, signing, both notarizations, the tag,
the GitHub release at 10:13 +07 https://github.com/stepankandrushin/MacPass/releases/tag/0.8.3.8 and the appcast.

- The DMG on a1 and the one downloaded from GitHub have the same SHA-256
  d8295c8ec4846801ec5448d3aeff6f99c412e1b6c6305beee4596ce20ee074e8 (6445228 bytes). Gatekeeper takes the DMG and the
  app as Notarized Developer ID, EMOJI - FZCO (38LK44494Q).
- https://stepankandrushin.github.io/MacPass/appcast.xml listed MacPass 0.8.3.8, sparkle:version 27280, right after.
- MPDocument.m did not change, but in the arm64 binary `-[MPDocument dataOfType:error:]` is 456 bytes later than in
  27220 (otool), so the save lines' imageOffsets in the log are now 216136 "Copying tree to save…", 216184 "Created copy…", 216204
  "Starting encryption…" and 216276 "Finished encryption…" (215680, 215728, 215748 and 215820 in 27220).

## The three Macs

Each install checked the DMG's hash, quit MacPass with NSRunningApplication terminate, moved the old app to the Trash
as "MacPass 0.8.3.7.app", ditto'd the new one from the mounted DMG to /Applications and started it with `open -g`. The
designated requirement is unchanged (bundle ID and team 38LK44494Q), so the Accessibility grants stay.

| | before | quit | now |
|---|---|---|---|
| a1 | not running since 2026-11-20 | | 0.8.3.8, used for the test below, then quit again |
| pro | pid 472 since 2026-11-19 14:49:51, merge-test.kdbx locked | in 1 s | pid 42571 since 10:16:09, merge-test.kdbx locked |
| a3 | pid 12103 since 2026-11-24 10:42:29, pass.kdbx unlocked, not edited | in 1 s | pid 89835 since 10:16:21, pass.kdbx locked |

- Not edited: on a3, the close button of the pass.kdbx window had AXEdited false, read with osascript over SSH right
  before the quit. On pro, SSH has no assistive access, so `heap` showed it instead: 1 MPDocument and no KPKTree or
  KPKMetaData, so merge-test.kdbx was locked and had nothing to save.
- The osascript on pro brought up "“sshd-keygen-wrapper” wants access to control “System Events”" on its screen. It was
  answered Allow with GuiIO, as a3 already allows it. It still fails there with "osascript is not allowed assistive
  access", since sshd-keygen-wrapper has no Accessibility on pro.
- **a3 reopened KP24.05.2021.kdb, not pass.kdbx**, locked: it was the last document opened there, and
  ReopenLastDatabaseOnLaunch takes the newest of the recent documents. The owner had closed it, so its window was closed
  through its close button (AXEdited false) and ~/cloud/pass.kdbx opened with `open -g -a /Applications/MacPass.app`,
  locked. heap then counted 1 MPDocument and 1 MPDocumentWindowController, so the closed locked document left nothing
  behind either. **The owner has to unlock pass.kdbx on a3 again.**
- pass.kdbx was not unlocked anywhere and kept its date 2026-12-01 23:28:17 and 682910 bytes on a1, a3 and pro.

## The test on a1

Scratch copies of Test_Password_1234.kdbx and .kdb went to /tmp/mp-close-test (mode 700). In the release, pid 84197:

1. The launch had reopened ~/cloud/pass.kdbx, locked. Its window was closed (AXEdited false), and heap counted no
   MPDocument, MPDocumentWindowController, KPKMetaData or KPKTree.
2. `open -a` opened both copies, and they came up as two tabs of one window. Both were unlocked with the test password
   through GuiIO.
3. Two unlocked documents gave 2 NSKVONotifying_MPDocument, 2 MPDocumentWindowController (one plain, one KVO),
   2 NSKVONotifying_KPKMetaData, 2 NSKVONotifying_KPKTree, 4 KPKGroup, 1 KPKEntry and 5 KPKTimeInfo.
4. Cmd-W closed the close-test-a.kdbx tab (AXEdited false). Right after: 1 MPDocument, 1 MPDocumentWindowController,
   1 KPKMetaData, 1 KPKTree, 3 KPKGroup, 0 KPKEntry and 3 KPKTimeInfo. MPDocumentSplitViewController and
   MPDocumentWindowDelegate also went from 2 to 1. Under 0.8.3.7 the closed tab kept all of these.
5. Closing close-test-b.kdb too left none of them.

Then File > Open Recent > Clear Menu emptied the list, File > Open opened ~/cloud/pass.kdbx (Go to Folder in the panel)
without unlocking it, its window was closed, and MacPass quit with NSRunningApplication terminate. The recent documents
file io.github.stepankandrushin.macpass.sfl4 now holds one bookmark, Users/s/cloud/pass.kdbx, so a launch reopens it
as before. The copies in /tmp were deleted.

## Still to come

- The 2026-12-11 timer check, next-prompts/2026-12-04-0917-check-macpass-timers-after-a-live-merge.md, now says that
  0.8.3.8 runs everywhere, that a3's process started at 10:16:21 without the leftover, and gives the new log offsets.
