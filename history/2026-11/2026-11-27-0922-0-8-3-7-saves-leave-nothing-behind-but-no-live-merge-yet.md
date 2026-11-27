# MacPass 0.8.3.7 after five saves on a3: no time info left behind, but no running MacPass has merged another Mac's save yet

This is the follow-up check of 2026-11-20-0943-0-8-3-7-timers-stay-low-but-no-merge-has-run-yet.md and it ran on
2026-11-27 at 09:10 from `me` over SSH as a scheduled task. pass.kdbx has been written since the last check. The save
path is now exercised and leaves nothing behind. The merge path has run only in processes that have ended since, so it
has still not been measured.

## Who wrote pass.kdbx

~/cloud/pass.kdbx on `me` now has the date 2026-11-26 23:49:43 and SHA-256
78e449184d7b69db1b43f151800073a4e90f82d24ad4455f96746477f954d7c4 at 682622 bytes, the same on a1, a3 and pro.
`cairn history pass.kdbx` in ~/cloud names the device of each revision. After the autosave of 2026-11-17 23:27:06 +07:

| time +07 | revisions | device |
|---|---|---|
| 2026-11-20 11:41:57 to 11:51:52 | 3 | a3 |
| 2026-11-20 11:52:20 | 1 | a1 |
| 2026-11-20 11:52:27 to 11:53:25 | 6 | a3 |
| 2026-11-20 20:59:39 | 1 | a3 |
| 2026-11-26 23:43:46 to 23:49:46 | 5 | a3, the last is revision 86227 |

The only merges of another Mac's save under 0.8.3.7 were thus on 2026-11-20 around 11:52, when a1's save came between
a3's. The two processes then were a3's MacPass started 2026-11-17 23:27:45 and a1's started 2026-11-19 15:29:24.
a3's quit with exit status 0 on 2026-11-23 at 16:37:49. a1's ended by the restart of a1 at 15:23 that day. Neither
can be measured now. The MacPass now running on a3 started after all of that and has merged nothing. Every revision
since it started is one of its own saves.

## The three Macs

| | a1 | a3 | pro |
|---|---|---|---|
| version | 0.8.3.7 (27220) | 0.8.3.7 (27220) | 0.8.3.7 (27220) |
| MacPass | not running | pid 12103, started 2026-11-24 10:42:29 | pid 472, started 2026-11-19 14:49:51 at boot |
| uptime | | 2 d 22:28 | 7 d 18:20 |
| documents | | pass.kdbx and KP24.05.2021.kdb, both unlocked | merge-test.kdbx locked |
| NSTimer | | 41 | 3 |
| MPExpirationTimer | | 12 | 0 |
| KPKTimeInfo, plain and KVO | | 8901 + 111 = 9012 | 0 |
| KPKEntry, plain and KVO | | 8696 + 26 = 8722 | 0 |
| NSKVONotifying_KPKGroup | | 290 | 0 |
| physical footprint | | 213.9 MB, peak 377.1 MB | 37.2 MB, peak 40.5 MB |

- a1: MacPass came back after the boot of 2026-11-20 at 15:24:40 as pid 791 and quit with exit status 0 at 18:05:50.
  There is no crash report and nothing has run it since. It was not started for this check.
- a3: `heap` counts 2 MPDocument, 2 KPKTree and 2 MPDocumentWindowController. The second document is
  ~/Downloads/KP24.05.2021.kdb, an old KeePass 1 file downloaded at 2026-11-26 22:40:29 and opened at 22:40:33. It
  heads MacPass's recent documents. MacPass logged three Touch ID key errors at 22:41:21, most likely when it was
  unlocked. Its nodes make up the difference from 2026-11-20, when pass.kdbx alone gave 6943 entries and 201 groups.
  The file size of pass.kdbx stayed within a few hundred bytes of 682622 through the five saves, so pass.kdbx did not
  take in the old file's entries.
- KPKTimeInfo is exactly KPKEntry plus the groups of both documents: 9012 against 8722 and 290. The 12
  MPExpirationTimer match the 12 of 2026-11-20. Every save copies the tree, and since this process started it
  has saved at least five times. Under 0.8.3.6 each of those copies would have left about one time info for each
  expiring entry and history item, at least 60 here, and as many NSTimer.
- pro has no tree in memory, so its numbers say nothing.

## The saves on a3

MacPass logs four NSLog lines for each save, which `log show` prints as `<private>`. In the ndjson style their first
backtrace frame tells them apart. In build 27220 the image offsets are 215680 for "Copying tree to save…", 215728 for
"Created copy…", 215748 for "Starting encryption…" and 215820 for "Finished encryption…". Only a day of them was still
in the log:

| save | copy | encryption |
|---|---|---|
| 23:43:44 | 0.252 s | 0.424 s |
| 23:43:56 | 0.249 s | 0.400 s |
| 23:44:11 | 0.280 s | 0.425 s |
| 23:49:20 | 0.259 s | 0.400 s |
| 23:49:43 | 0.256 s | 0.399 s |

The copy does not get slower from one save to the next. Without the fix, each copy in the benchmark of 2026-11-17
took about 0.47 s longer than the one before.

## Log and reports

- `log show --last 1d` for "HID response delay" in MacPass found nothing on a1, a3 or pro.
- No MacPass report is in /Library/Logs/DiagnosticReports or ~/Library/Logs/DiagnosticReports on any of the three
  Macs. The two cpu_resource reports of the Debug build from 2026-11-17 on a1 are gone too.

Nothing was sampled and nothing in the code was changed. No timer count grew beyond the nodes, and no delay over 10 s
was found. pass.kdbx was not touched, and no MacPass was started or unlocked.

## Still to come

A merge reaches a3's MacPass only when another device writes pass.kdbx. With MacPass closed on a1 since 2026-11-20
and pro holding only merge-test.kdbx, nothing will until pass.kdbx is open on a second Mac again. The next check is
next-prompts/2026-11-27-0922-check-macpass-timers-after-a-live-merge.md on the schedule for 2026-12-04 as `run: auto`
