# MacPass 0.8.3.7 after two and a half days: 25 and 30 NSTimer on a1 and a3, but no merge has run under it yet

The check of 2026-11-17-2320-hangs-from-keepasskit-expiration-timers.md was run on 2026-11-20 at 09:26 from `me` over
SSH. It is a scheduled task. No timers are piling up, but nothing has yet exercised the merge path that piled them up
under 0.8.3.6.

## The three Macs

| | a1 | a3 | pro |
|---|---|---|---|
| version | 0.8.3.7 (27220) | 0.8.3.7 (27220) | 0.8.3.7 (27220) |
| MacPass started | 2026-11-19 15:29:24 | 2026-11-17 23:27:45 | 2026-11-19 14:49:51 at boot |
| uptime | 17:56 | 2 d 09:58 | 18:36 |
| database | pass.kdbx unlocked | pass.kdbx unlocked | merge-test.kdbx locked |
| NSTimer | 25 | 30 | 3 |
| MPExpirationTimer | 12 | 12 | 0 |
| KPKTimeInfo | 7085 | 7095 | 0 |
| KPKEntry | 6943 | 6943 | 0 |
| KPKGroup (NSKVONotifying_KPKGroup) | 201 | 201 | 0 |
| physical footprint | 124.5 MB, peak 283.3 MB | 162.8 MB, peak 249.7 MB | 38.5 MB |

Under 0.8.3.6 a3 held 14672 NSTimer and 21732 KPKTimeInfo after ten days. Under 0.8.3.5 a1 held 14524 and 21582 after
three and a half days. Now KPKTimeInfo is a little below the 7144 entries and groups, so no time info is left behind.
There are 12 MPExpirationTimer, one for each time info with an expiration date still ahead, the same on both Macs.
On pro the database is locked, so there is no tree in memory and the numbers say nothing about it.

## No merge yet

pass.kdbx was last written at 2026-11-17 23:27:03. That was the autosave of the 12-minute merge on a3 just before
0.8.3.7 went in. The copies on `me`, a1, a3 and pro have the same SHA-256
0fe041298042cfead3c7b1d88b6a12f725f524b121a1ca408183a1875a64de4b. No Mac has saved it since, so 0.8.3.7 has not yet
merged another Mac's save or copied the tree for a save of its own. 0.8.3.6 would have shown the same low counts in
that state: only the copies made by merges and saves were left behind. These numbers cannot tell the fix from the
old code yet. pass.kdbx was not touched to force a merge.

## Log and reports

- `log show --last 3d` with `process == "MacPass" AND eventMessage CONTAINS "HID response delay"` found nothing on
  a1, a3 or pro. That proves less than it seems. The 20.11 s delay that a3 logged at 2026-11-17 22:52:24 under 0.8.3.6
  is no longer in its log, although other messages from that minute still are. No process on a1 or a3 logged an
  "HID response delay" in the last day. Such messages do not seem to last three days, so a delay from before about
  2026-11-19 could have been missed.
- No MacPass report in /Library/Logs/DiagnosticReports or ~/Library/Logs/DiagnosticReports is newer than 2026-11-17
  on any of the three Macs. a1 still has two cpu_resource reports from 2026-11-17 23:13 and 23:19. They came from
  the Debug build in /private/tmp that the history entry used for its benchmark, version 0.8.2 (00), and not from
  the installed app.

## The restarts of 2026-11-19

- On a1, MacPass was started anew at 15:29:24. In the minute before, the log shows key equivalents and clicks in a
  MacPass. Two MacPass processes were running: 76627, the app in /Applications, and 75365, under a second
  RunningBoard identity. There is no crash report, so it was a quit by hand, not a crash.
- pro booted at 14:49, and MacPass came back with merge-test.kdbx locked.

Nothing was sampled and nothing in the code was changed: no timer count reached the thousands and no delay over 10 s
was found. The follow-up check after the first real merges is
next-prompts/2026-11-20-0943-check-macpass-timers-after-pass-kdbx-merges.md on the schedule for 2026-11-27.
