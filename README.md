# terminal_setup

On some projects I do almost all of my work with AI agents on remote machines, so I spend most of my time in the terminal.
This repo saves my terminal environment so I can restore it quickly on any machine. It doesn't include AI agent configuration, because that changes from project to project.

My terminal development environment: **Neovim (NvChad)** + **tmux** + a session script.

## Layout

Each top-level folder is a [GNU Stow](https://www.gnu.org/software/stow/) package that mirrors `$HOME`:

| Package | Installs to |
|---|---|
| `nvim/` | `~/.config/nvim` (NvChad v2.5 custom config, plugin versions pinned in `lazy-lock.json`) |
| `tmux/` | `~/.tmux.conf` |
| `bin/`  | `~/.local/bin/` (tmux session script, `sbs` diff viewer) |
| `delta/` | `~/.config/delta` (side-by-side diff settings) |
| `shell/` | `~/.config/terminal_setup/bell.sh` (Bash and Zsh function) |

## Requirements

- Neovim ≥ 0.10
- tmux
- [JetBrains Mono](https://www.jetbrains.com/lp/mono/) in your terminal (WezTerm falls back to its built-in Nerd Font symbols for icons)
- GNU Stow (`install.sh` installs it via brew/apt if missing)
- [Hunk](https://github.com/modem-dev/hunk#install) for `sbs` (`install.sh` installs it via Homebrew when available)
- [Delta](https://github.com/dandavison/delta) for `sbs --delta` (`install.sh` installs it via brew/apt if missing)

## Install

```sh
git clone <repo-url> ~/dev/terminal_setup
cd ~/dev/terminal_setup
./install.sh
```

`install.sh` is safe to re-run. Existing non-symlinked configs are moved to `*.bak.<timestamp>`.

## Terminal bell

`./install.sh` adds a line to `~/.bashrc` or `~/.zshrc` based on `$SHELL` (respecting `$ZDOTDIR` for Zsh).
Open a new shell or run `source ~/.config/terminal_setup/bell.sh` to use it immediately.

`bell` rings the terminal bell and returns the previous command's exit status.

```sh
bazel build //...; bell     # always
echo $?                     # original build status
bazel build //... && bell   # only on success
bazel build //... || bell   # only on failure
```

When a bell rings in another tmux window, tmux marks its label with 🔔 and a yellow
background until you visit it. It also forwards the bell to your terminal and
shows a message for three seconds.
Press `prefix` then `A` to jump to the next window with an alert.

## Language servers

The config enables `clangd` for C/C++, `ty` for Python type checking and navigation, and `marksman` for Markdown. Install their binaries with `:MasonInstall clangd ty marksman`.
Configure `ty` per project in `ty.toml` or under `[tool.ty]` in `pyproject.toml`.
To enable `starpls` for Starlark or `ruff` for Python linting and formatting, uncomment its line in `nvim/.config/nvim/lua/configs/lspconfig.lua` and install its binary with `:MasonInstall <name>`.

Markdown is linted with `markdownlint-cli2` via `nvim-lint` (`:MasonInstall markdownlint-cli2`); rules can be tuned per project with a `.markdownlint.yaml`.
Add linters for other filetypes in `nvim/.config/nvim/lua/configs/lint.lua`.

## Local overrides

Anything machine-specific or private goes in untracked files:

- `~/.tmux.local.conf`: sourced at the end of `.tmux.conf`

## Session script

Creates a named tmux session, or attaches to it if it already exists:

```sh
tmux-session <name>
tmux-session ls       # list running sessions and ones with a template
```

New sessions are built from a template in `~/.config/tmux-session/`: `<name>.conf` if it exists, otherwise `default.conf` (an `editor` window running `nvim` plus a `shell`).
Each line defines a window as `name | directory | command`. The directory defaults to the current one, the command is optional, and `~` and `$SESSION` are expanded.
`example.conf` is a commented template to copy from:

```
editor | ~/dev/$SESSION | nvim
shell  | ~/dev/$SESSION |
```

Without any template you get a plain session in the current directory. Inside tmux the script switches the client to the session instead of nesting it.

## Diffs

`sbs` opens unified diffs in Hunk's interactive split view with syntax highlighting and line numbers. It works with any VCS that outputs a Git-style diff.

```sh
vcs diff | sbs        # diff from stdin
sbs change.patch      # patch file
sbs old.txt new.txt   # two files
```

Use `--delta` for the Delta pager. In Delta, `n` / `N` jump to the next / previous file and `q` quits. Settings live in `delta/.config/delta/config`.

```sh
vcs diff | sbs --delta
sbs --delta change.patch
sbs --delta old.txt new.txt
```

To use Delta from Git, add this to `~/.gitconfig`:

```ini
[include]
    path = ~/.config/delta/config
[core]
    pager = delta
[interactive]
    diffFilter = delta --color-only
```
