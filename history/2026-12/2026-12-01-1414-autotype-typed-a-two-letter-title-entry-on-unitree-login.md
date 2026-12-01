# Auto-Type typed 95.131.13.46:5938 on the Unitree login page: an entry titled "ti" in the old KP24.05.2021.kdb matched "UnitreeRobotics"

On a3, global Auto-Type on https://shop.unitree.com/account/login typed `95.131.13.46:5938` into the page. Nothing
was wrong in the code path; the match rules did what they say.

## What MacPass saw and matched

- The Chrome window title read through Accessibility was `Account – UnitreeRobotics - Google Chrome - Stepan`, and the
  page URL `https://shop.unitree.com/account/login`.
- Settings of io.github.stepankandrushin.MacPass: title matching on (the default), `AutotypeMatchURL = 1`, host and
  tag matching off.
- MacPass had two databases open in tabs, `pass.kdbx` and `KP24.05.2021.kdb`, and global Auto-Type searches every
  open document (`_autotypeContextForDocuments:` in `MacPass/MPAutotypeDaemon.m`).
- `KP24.05.2021.kdb`, group `Backup`, has an entry titled `ti` with username `95.131.13.46:5938` (it looks like an
  unfinished copy of `TIPPOGRAF/tipografiya-demakova38`, which has the same username). The title rule in
  `MacPass/MPDocument+Autotype.m` matches when the window title contains the entry title, case-insensitively, as a
  bare substring: "Robo**ti**cs" contains `ti`.
- The Unitree entry in `pass.kdbx` (group `sites`) could not match: its title is `https://shop.unitree.com/`, which the
  window title does not contain, and its URL field is empty, so URL matching has nothing to compare.
- With exactly one candidate and "always show candidate selection" off, the daemon types it without asking, so the
  default sequence put the `ti` entry's username into the email field.

Any page whose window title contains "ti" (Settings, Notion, Activity, ...) gives the `ti` entry as a candidate while
`KP24.05.2021.kdb` is open; it is typed unasked wherever the right entry does not match too.

## How it was found

The entry was found through Accessibility on the running MacPass: the toolbar search field set to `95.131.13.46` in
each tab, and the result rows read (group, title, username, URL only). The search fields were put back afterwards:
`unitre` in `pass.kdbx`, empty in `KP24.05.2021.kdb`. Nothing in either database was changed.
