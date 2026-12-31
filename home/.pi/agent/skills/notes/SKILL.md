---
name: notes
description: Read, search, export, and edit the user's Apple Notes with the `notes` CLI (notesctl). Use when the user asks about something in Apple Notes or wants to create or change a note. Not for the Obsidian vault.
---

# Apple Notes (`notes` CLI)

`~/.local/bin/notes` (symlink to `notesctl`) reads the Notes database directly and
writes through Notes.app automation.

Run `notes --help` or `notes <command> --help` for full options. Add `--json` for
machine-readable output.

## Reading

```bash
notes folders                 # folders with note counts
notes notes                   # list notes by modification date
notes search "wifi"           # case-insensitive substring search
notes search --folder Notes "term"
notes show <id>               # numeric ID or UUID; add --markdown for Markdown
notes pinned
notes export ...              # JSON, Markdown, or HTML
```

## Writing (through Notes.app)

```bash
notes create --title "Title" --body "Text" [--folder Notes]
notes append --title "Title" --text "More text"   # or --id <ref>; --dry-run available
notes import-markdown --file note.md [--title T]   # or --text; --append-to <ref>
notes move <ref> --folder Notes
notes delete <ref>            # moves to Recently Deleted; --dry-run available
```

Write commands take a Notes Automation ID (or a UUID with `--private`), not the
numeric `id` shown by read commands. Read commands' `--json` output includes the UUID
as `identifier`. Where a command accepts `--title`, using it is simplest.

Deeper edits (`edit`, `checklist`, `pin`, `add-tag`, `attach`, etc.) need `--private`
and exact UUIDs. Check the subcommand's `--help` before using them.
