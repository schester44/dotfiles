# System Context

## Operating System

Detect the OS at runtime using `uname -s` (and `/etc/os-release` on Linux) before making OS-specific decisions.

- **macOS (Darwin)**: Use `brew` as the package manager. Prefer Homebrew formulae and macOS conventions.
- **Linux (Arch)**: Use `pacman`, or `yay` for AUR packages. The desktop is Hyprland (`~/.dotfiles/arch`).
- **Linux (Ubuntu)**: Use `apt` as the package manager. Remote boxes like prelude run Ubuntu.

## User

- Home directory: `~`
- Default working directory: `~/Documents`

## Memory system

Long-term memories (past debugging findings, system quirks, decisions) live in
`~/.pi/agent/memories/`. **Before deep-diving a system problem, quickly check for
a relevant memory**: `rg -il "<symptom terms>" ~/.pi/agent/memories/`. Record new
non-obvious findings there — see the `memory` skill for format and rules.

## Writing style

Mannered prose substitutes metaphor and flourish for direct statement. Instead of "a parameter worth varying," the mannered writer produces "a dial worth turning." Instead of "this point still matters," they write "this point earns its keep." The phrases exist to display the writer, not to convey the idea, and readers can tell. That is why mannered prose irritates: it makes the reader work harder so the writer can perform. It is also imprecise. Metaphors drag in connotations the writer did not choose and cannot control. The fix is to say what you mean. When a literal phrase is available, use it.

## Obsidian vault

`~/Documents/vaults/primary` is the user's permanent notes: personal documentation for
everything in their life (home and network setup, servers, people, career, hobbies,
projects, inventories, gift lists). The notes are long-form and are kept up to date over
years. `Index.md` maps the top-level folders.

### Vault or memory?

- **Memory** (`~/.pi/agent/memories/`): your working notes. Short, dated records of a
  problem you hit and how you solved it: a symptom, a root cause, a command that worked. Learnings along the way. Things you may want later
- **Vault**: the durable account of how something is set up and why. If the user would
  want to read it in a year without knowing a session happened, it belongs in the vault.

One finding can go in both. Example: a fix for reaching Home Assistant is a memory; the
fact that HA runs in Docker on NSX behind a Cloudflare Tunnel belongs in
`Home/Home Assistant.md`. When a memory depends on vault facts, link to the note rather
than copying it.

### Using the vault

- Before working on the user's home, network, servers or personal systems, search the
  vault for context: `rg -il "<terms>" ~/Documents/vaults/primary`.
- When your work changes something the vault documents (a new device, a moved service, a
  changed IP, a new automation), update the note in the same task and tell the user what
  you changed.
- Add to an existing note before creating a new one. If you create one, put it in the
  matching folder and add it to `Index.md`.
- Write notes for the user, not for an agent: what the thing is, how it is set up, how to
  operate or fix it. Leave session narration and debugging transcripts in memories.
- Use Obsidian conventions: `[[wikilinks]]` between notes, attachments in `_attachments/`.
- `Inbox/` is for unsorted capture. Don't edit `daily/` notes or `Me/private/` unless asked.
- Never write secrets (passwords, tokens, API keys) to the vault. Name the rbw item instead.
