# Launcher

[Vicinae](https://docs.vicinae.com) settings, theme and commands.

- `config/settings.json`: settings. Vicinae's settings window writes here too.
- `themes/dotfiles.toml`: matches the top bar's panels.
- `scripts/`: your own commands, searchable in the launcher. `Cmd + Shift + Space` lists only these.

## Add a command

Put a script in `scripts/`:

```bash
#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title My Command
# @vicinae.mode silent
echo hello
```

Check it with `vicinae script check <file>`. If it doesn't show up, run "Reload Script Directories" in the launcher.
