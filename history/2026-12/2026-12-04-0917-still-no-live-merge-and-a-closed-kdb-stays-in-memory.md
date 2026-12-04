# MacPass 0.8.3.7 on a3 after ten days: timers stay down, still no live merge, and the closed KP24.05.2021.kdb stays in memory

This is the follow-up check of 2026-11-27-0922-0-8-3-7-saves-leave-nothing-behind-but-no-live-merge-yet.md and it ran
on 2026-12-04 at 09:08 from `me` over SSH as a scheduled task. No other device has written pass.kdbx, so the merge path
has still not been measured in a running MacPass. The timer counts on a3 are where they should be. A different leftover
turned up: the old KeePass 1 file that was closed after 2026-12-01 is still in MacPass's memory.

## Who wrote pass.kdbx

~/cloud/pass.kdbx on `me` now has the date 2026-12-01 23:28:17 +07 and SHA-256
094c60c92fe602b11681e1de5238533501fa7cbc0d17f701962eec76116b006d at 682910 bytes. `cairn history pass.kdbx` after
revision 86227:

| time +07 | revision | device | size |
|---|---|---|---|
| 2026-12-01 14:03:42 | 105476 | a3 | 682702 |
| 2026-12-01 14:37:24 | 105690 | a3 | 682718 |
| 2026-12-01 23:28:20 | 108290 | a3 | 682910 |

The last revision of another device is still a1's at 2026-11-20 11:52:20 +07. a3's MacPass started on 2026-11-24 at
10:42:29, so every revision since it started is one of its own saves, and it has merged nothing.

## The three Macs

| | a1 | a3 | pro |
|---|---|---|---|
| version | 0.8.3.7 (27220) | 0.8.3.7 (27220) | 0.8.3.7 (27220) |
| MacPass | not running | pid 12103, started 2026-11-24 10:42:29, up 9 d 22:27 | pid 472, started 2026-11-19 14:49:51, up 14 d 18:19 |
| documents | | pass.kdbx open, KP24.05.2021.kdb closed but in memory | merge-test.kdbx locked |
| NSTimer | | 37 | 3 |
| MPExpirationTimer | | 12 | 0 |
| KPKTimeInfo, plain and KVO | | 8764 + 93 = 8857 | 0 |
| KPKEntry, plain and KVO | | 8539 + 36 = 8575 | 0 |
| KPKGroup, KVO and plain | | 231 + 51 = 282 | 0 |
| MPDocument, KPKTree | | 2, 1 | 1, 0 |
| physical footprint | | 235.3 MB, peak 455.8 MB | 37.2 MB, peak 40.5 MB |

- a1: MacPass has not run since it quit on 2026-11-20 at 18:05:50. Its recent documents list was last written at
  18:05:54, and the log has no MacPass line in 14 days.
- a3: KPKTimeInfo is exactly KPKEntry plus the groups, 8857 against 8575 and 282. The 12 MPExpirationTimer are the same
  12 as on 2026-11-20 and 2026-11-27, and NSTimer went from 41 to 37. Unlike the last checks, 51 groups are plain
  KPKGroup and not NSKVONotifying_KPKGroup. They belong to the closed document below. The peak footprint went from
  377.1 MB to 455.8 MB.
- pro has no tree in memory, so its numbers say nothing.

## The closed KP24.05.2021.kdb

On 2026-12-01 a3 had pass.kdbx and ~/Downloads/KP24.05.2021.kdb open in two tabs
(2026-12-01-1414-autotype-typed-a-two-letter-title-entry-on-unitree-login.md). Now the Window menu lists only
pass.kdbx and its window has no tab bar. The window server holds two MacPass windows of 1322×841, one on screen and
one off it. KP24.05.2021.kdb was thus closed after 2026-12-01 14:14. a3's log does not say when, and it has no
exception, observer or inconsistency message from MacPass since then.

`leaks 12103 --traceTree=<address>` gives the direct referrers. It only reads memory, as `heap` does:

- The document at 0x7a8532f800 is pass.kdbx. Its window controller holds it, it holds the only KPKTree, and the tree
  holds the first KPKMetaData.
- The document at 0x7a85c62000 is KP24.05.2021.kdb. MPDocumentController still has it in `_documents`. It still holds
  its KPKCompositeKey, so it was not locked: `_lockDatabaseForDocument:` sets the key to nil. Its tree is gone, as
  `-[MPDocument close]` in MacPass/MPDocument.m sets it to nil before `[super close]`. Its window controller and the
  off-screen window are still alive.
- Its KPKMetaData is held only by an `_NSBindingInfo`, as a binding's retained controller.
- Each of the 51 plain KPKGroup is held only by an NSTreeControllerTreeNode, so the outline of the closed window still
  holds the groups. Their entries hang in the groups' arrays.

The close took the window off the screen and out of the Window menu, but the document stayed in the document
controller with its window controller. Why `-[NSDocument close]` did not finish is not known. On 2026-11-20 pass.kdbx
alone gave 6943 entries and 201 groups, and on 2026-11-27 both documents gave 8722 and 290. About 1630 of
KP24.05.2021.kdb's roughly 1780 entries and 81 of its 89 groups are thus still in memory with their time infos. That
is why the time infos still match the nodes, and why it is no timer fault: the leftover nodes hold no
MPExpirationTimer, since there are 12, as with pass.kdbx alone. The leftover does not grow with saves or merges. It stays
until MacPass quits, and so do the closed database's entries.

Auto-Type searches every document of the controller, but `autotypContextsForWindowTitle:` walks `self.root`, which is
nil for the closed one. The entry "ti" from KP24.05.2021.kdb thus no longer matches "UnitreeRobotics".

## Log and reports

- `log show --last 1d` for "HID response delay" in MacPass found nothing on a1, a3 or pro.
- No MacPass report is in /Library/Logs/DiagnosticReports or ~/Library/Logs/DiagnosticReports on any of the three
  Macs. The reports newer than 2026-11-27 are those of other processes.
- No line from /MacOS/MacPass, the four NSLog lines of each save, is left in a3's log for the last nine days. The three
  saves of 2026-12-01 are gone, so their copy times could not be read. Lines from the system frameworks in MacPass go
  back to 2026-11-26.

Nothing was sampled and nothing in the code was changed. No timer count grew beyond the nodes, and no delay over 10 s
was found. pass.kdbx was not touched, and no MacPass was started or unlocked. `osascript` only read a3's window list
and Window menu.

## Still to come

- MacPass has pass.kdbx open on no second Mac. a1 has not run it since 2026-11-20, and pro has only merge-test.kdbx,
  locked. infra/hosts/a3.md says MacPass is used on a3 only. Until pass.kdbx is open in MacPass on a second Mac and that
  Mac saves it, nothing reaches a3 to merge.
- The next check is next-prompts/2026-12-04-0917-check-macpass-timers-after-a-live-merge.md on the schedule for
  2026-12-11 as `run: auto`.
- Why a closed document stays in memory is next-prompts/2026-12-04-0917-free-a-closed-document-in-macpass.md, not on
  the schedule.
