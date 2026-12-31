---
name: reminders
description: Read and edit the user's Apple Reminders (iCloud lists, groceries, due/overdue items) with the `reminders` CLI. Use when the user asks about their reminders, to-dos, tasks, or grocery list, or wants to add, complete, or change one.
---

# Apple Reminders (`reminders` CLI)

`~/.local/bin/reminders` (alias `remctl`) is RemCTL, a Reminders CLI. Commands run
through a signed helper app in `/Library/RemCTL` that holds the Reminders, Full Disk
Access and Automation permissions, so no extra setup is needed.

Run `reminders --help` or `reminders <command> --help` for full options. Add
`--format json` (global) or `--json` (most subcommands) for machine-readable output.

## Lists

Lists: Personal (a group containing Tech), All (pinned smart list), Groceries 🥕
(sectioned), Save For Later. Check with `reminders lists`, since these change.

## Common commands

```bash
reminders lists                     # lists and groups
reminders today                     # due today + overdue
reminders upcoming [N]              # next N days (default 7)
reminders overdue
reminders flagged
reminders show "Groceries 🥕"       # one list, grouped by section
reminders search "dentist"
reminders info <id>                 # full detail of one reminder

reminders add "Call plumber" -l Personal -d "tomorrow 9am" -p high
reminders add "Milk" -l "Groceries 🥕" --grocery
reminders done <id>
reminders edit <id> ...             # see `reminders edit --help`
reminders delete <id>
```

`add` also supports `--notes`, `--recurrence` (e.g. `weekly mon,wed,fri`), `--alarm`,
`--tags`, `--url`, `--section`, `--subtask` and location alarms.

## Troubleshooting

`reminders doctor` diagnoses helper and permission problems. `reminders onboard`
requests access again.
