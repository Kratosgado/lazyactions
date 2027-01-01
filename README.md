# lazyactions

A lazygit-style TUI for GitHub Actions, written in [Blood](https://github.com/anomalyco/blood).
A port of [nnnkkk7/lazyactions](https://github.com/nnnkkk7/lazyactions) (MIT), with secrets,
variables and environments added.

## Requirements

- [`gh`](https://cli.github.com/), logged in (`gh auth login`) or with `GH_TOKEN`/`GITHUB_TOKEN` set
- `git`, and a repository whose `origin` is on github.com
- `wl-copy`, `xclip` or `pbcopy` for copying (without one, the text is shown to copy by hand)

![lazyactions showing the workflows, runs and jobs panels beside a job log](docs/screenshot.png)

## Install

Linux (x86-64, arm64) and macOS (Apple Silicon):

```sh
curl -fsSL https://raw.githubusercontent.com/Kratosgado/lazyactions/main/install.sh | sh
```

It verifies the download against the release checksums and installs to `~/.local/bin`
(`INSTALL_DIR` and `LAZYACTIONS_VERSION` override). You can also take an archive from
[Releases](https://github.com/Kratosgado/lazyactions/releases).

Arch Linux:

```sh
git clone https://github.com/Kratosgado/lazyactions.git
cd lazyactions/packaging/aur && makepkg -si
```

From source, with [Blood](https://github.com/anomalyco/blood) and Clang:

```sh
blood build lazyactions.main -o lazyactions
```

Windows is not supported.

## Run

```sh
lazyactions                # the repository you are in
lazyactions /path/to/repo
```

## Releasing

```sh
scripts/release.sh patch      # or minor, major, or an explicit 1.2.3
```

It bumps the version, runs `blood check` and `blood test`, commits, tags and pushes. CI then
builds the three targets and publishes the release. `--no-push` stops after tagging and
`--force` moves an existing tag. Afterwards, set `pkgver` in `packaging/aur/PKGBUILD` and
run `updpkgsums` there.

## Configuration

lazyactions looks like lazygit out of the box, and reads the theme from your lazygit config
(`LG_CONFIG_FILE` is honoured). Its own file, `~/.config/lazyactions/config.yml` (or the path in
`LAZYACTIONS_CONFIG`), overrides that. It takes the same keys; see
[`config.example.yml`](config.example.yml).

Named colours are your terminal's palette, so the app follows the terminal theme.

## Features

| Area | Features |
|---|---|
| Browse | Workflows, runs (status icon, number, event, branch) and jobs in three scrolling panels; Info tab with run, job and step details |
| Logs | Step list with "All logs", full-screen view, timestamps, error/warning/keyword colours, wrapping, follows the end |
| Actions | Trigger `workflow_dispatch`, cancel (with confirmation), rerun, rerun failed jobs, copy URL |
| Secrets | List, create, update and delete, for the repository and each environment |
| Variables | List with values, create, update and delete, for the repository and each environment |
| Environments | List, protection rules (reviewers, wait timer, branch policy), create, delete |
| Navigation | Vim-style keys, mouse clicks and wheel, filtering, help popup |
| Safety | Credentials in logs are redacted; secret input is masked and reaches `gh` on stdin |
| Reliability | Retries with backoff on rate limits and server errors; refreshes while runs are active |

## Keys

| Key | Action |
|---|---|
| `A` `S` `V` `E` | Actions, Secrets, Variables, Environments |
| `j` `k` `↓` `↑` | Move in a list, pick a step, or scroll logs |
| `w` / `s` | Previous / next job |
| `h` `l` `←` `→` `Tab` `Shift+Tab` | Move between panes |
| `1` / `2` | Info / Logs tab |
| `Enter` / `Esc` | Focus log (or open an environment's secrets) / back |
| `t` `c` `r` `R` | Trigger, cancel, rerun, rerun failed jobs |
| `n` `e` `d` | New, edit, delete |
| `y` | Copy URL, secret name or variable value |
| `/` | Filter |
| `L` | Full-screen log |
| `PgUp` / `PgDn` | Page through logs |
| `Ctrl+r` | Refresh |
| `?` / `q` | Help / quit |

In a form, `Tab` switches field, `Ctrl+u` clears it and `Enter` saves. Paste multi-line secrets
such as PEM keys directly into the value field.

## Differences from the original

- Talks to GitHub through `gh`, so the app never holds your token.
- `t` triggers on the repository's default branch, not always `main`.
- A path argument works (the original documents it but ignores it).
- Terminal escape codes in logs are stripped, not rendered.
- A step gets a status icon only when its log group has the step's name (the original matched by
  position, which often marks the wrong step).
- `workflow_dispatch` inputs are not prompted for, as in the original.
- Editing environment protection rules is not supported.
