# TODO

Open items carried over from the stow → chezmoi migration (completed
2026-10-08 on shiva, dadfi and ifrit). The full migration log is in git
history: `git log --all -- MIGRATION.md`.

## Machines

- [x] **ifrit: Homebrew only.** Migrated retained MacPorts tools to Homebrew
      or existing mise/uvx-managed tools, removed MacPorts, and switched
      dotfiles package install/update to Homebrew only.
- [x] **ifrit: environment secrets → 1Password.** Added the private
      `~/.local/sh/ifrit.secrets.zshenv` with references into the `dotfiles`
      vault; non-private Moov environment settings live in `ifrit.zshenv`.
      Chezmoi skips the secret-backed target when the 1Password CLI is
      unavailable.

## Decisions parked

- [ ] **Docker access** stays on `sudo docker`. Options and tradeoffs: README
      "Docker".
- [ ] **herdr handoff on Omarchy:** shiva keeps Omarchy's packaged herdr (no
      `--handoff`, restart after `omarchy update`). Switch to the official
      installer only if that becomes a pain.
- [ ] **`sysup` name:** looking for something snarkier.

## Herdr app (`herdr-app`)

Trying the desktop app next to the herdr TUI. Only `settings.json` is ported
(theme, pane scrollbars); the app has no prefix key, and its cmd defaults
already cover the TUI's prefix bindings. Still to port if the app sticks:

- [ ] **Install:** the app's installer
      (`curl -fsSL https://releases.herdr.dev/app/install.sh | sh`) isn't in a
      `run_once_` script yet.
- [ ] **Popup scripts:** `herdr-workspace-*` and `herdr-agent-waiting` call
      the TUI's `herdr workspace/tab/pane/agent` API; port to `herdr-app do`
      and `hc`.
- [ ] **Vim-aware ctrl-h/j/k/l:** a mod that passes the key through to nvim
      and otherwise runs `pane.go`, plus the nvim side
      (`nvim/lua/plugins/herdr.lua`).
- [ ] **Previous space** (TUI `prefix+ctrl-b`): no app command; needs a mod.
- [ ] **Sidebar git rows, tab-bar zoom/hostname, window title,
      herdr-fingers:** cloned layout or mods.
