# dotfiles

The whole machine is described declaratively in a single file — [`mise.toml`](mise.toml), a symlink to [`home/.config/mise/config.toml`](home/.config/mise/config.toml). Everything that lands in `$HOME` lives under `home/` at the path it has there; the repo root holds only what belongs to the repo itself.
macOS only.
Requires mise 2026.11.4 or newer; CI uses 2026.11.4 explicitly.
It is applied by [`mise bootstrap`](https://mise.jdx.dev/bootstrap.html): system
packages, git repos, dotfile symlinks, login shell and tools.

## A new mac, from scratch

Five steps. You will be asked for a password twice — that is normal, it is
spelled out below where.

### 1. Xcode Command Line Tools

On a clean macOS `git` and `make` are stubs, so the very first command pops up
the GUI installer. Better to launch it up front and wait:

```sh
xcode-select --install
```

### 2. Get a GitHub token

`[tools]` is almost entirely on `latest`, so mise goes to `api.github.com` for
versions, where anonymous access gets 60 requests per hour — not enough for a
toolset this size. Normally the token comes from `gh`
(`github.credential_command` in `[settings]`), but on a fresh machine `gh` is not
authenticated yet, so for the first run the PAT has to be pulled out of 1Password
by hand (from a phone or the web). Without a token bootstrap does not fail, but it drowns in `429`s and
retries.

### 3. Clone over https

There are no ssh keys on a new machine yet, so not `git@`:

```sh
git clone https://github.com/mokevnin/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

It stays on https: `.gitconfig` turns the ssh addresses of GitHub into https ones.

### 4. Run it

```sh
export GITHUB_TOKEN=…   # from step 2
make install
```

`make install` = install Homebrew, install mise with it, and run `mise bootstrap
--yes`. Nothing has to be on the machine beforehand. Run it **from
`~/dotfiles`** — why, is explained below in "What lives where". The `--yes` flag
is also what keeps mise from asking whether you trust the config.

What happens, in order:

| | |
|---|---|
| `brew` target | installs Homebrew if it is missing — **asks for a password** |
| `mise` target | `brew install mise` |
| `pre-packages` hook | the same Homebrew installer, for the case where bootstrap is run without the Makefile. Here brew already exists, so it does nothing |
| `[bootstrap.packages]` | brew formulae and casks, GUI apps included. `pkg` casks (`zoom`, `nordvpn`, `session-manager-plugin`) go through `installer(8)` and **ask for a password** |
| `[bootstrap.directories]` | creates `~/Downloads/Screenshots`, the folder the screenshot preference below points at. macOS does not create it, and a screenshot taken into a missing folder goes nowhere |
| `[bootstrap.repos]` | clones oh-my-zsh — only its plugin files are used |
| `[dotfiles]` | symlinks `~/.config/nvim`, `~/.config/mise/config.toml`, `~/.gitconfig`, `~/.config/starship.toml`, `~/.claude/CLAUDE.md` (also as the `AGENTS.md` of Codex), `~/.config/fnox/config.toml`, `~/.config/zsh/rc.zsh`, and writes the one line of `.zshrc` that sources the last of them |
| `[bootstrap.user]` | login shell set to `/bin/zsh`. macOS has shipped zsh as the default since Catalina, so on a stock mac this is already true and nothing happens — the line is here to state it, not to change it |
| `[bootstrap.macos]` | the preferences that were changed on this machine by hand: Dock on the left and hidden, tap to click, every text substitution off, screenshots into `~/Downloads/Screenshots`. Only these — anything still at the macOS default is deliberately not declared. Neither Dock nor Finder is restarted, so `killall Dock` afterwards |
| `mise install` | the whole toolset, `yc` included. The longest part |

If mise is already on the machine, steps 3–4 collapse into a single command:

```sh
mise bootstrap --from https://github.com/mokevnin/dotfiles.git --from-dir ~/dotfiles --config-dir home/.config/mise --yes
```

### 5. A new shell

```sh
exec zsh
```

Until then none of this exists in the current session — `.zshrc` was written
after it had already started.

### What is left to do by hand

The repo describes the machine, but not the accounts. These will not show up on
their own:

- the ssh key, see [below](#the-ssh-key)
- the GitHub tokens, a fine-grained one per owner: the owners are the entries of
  the `github` profile in `~/.config/fnox/config.toml`, and
  `fnox set MOKEVNIN --global -P github` asks for one. Give it Contents, Issues
  and Pull requests to write and Actions to read. `git` and `gh` pick the token by
  the owner of the repository; an owner without one, and a repository its token
  was not given, are reached with `fnox exec -P admin -- git ...` and Touch ID
- the login `gh` falls back to outside a repository:
  `fnox get MOKEVNIN -P github | gh auth login --with-token`. A login through the
  browser, of `gh` or of another tool that asks for the `repo` scope, brings a
  token for every repository and bypasses all of the above
- the login of `glab`, after the `gitlab-admin` token below is in place:
  `fnox exec -P gitlab-admin -- ~/dotfiles/home/.config/fnox/glab-everyday.sh`
- logins: claude, codex
- tokens: `//npm.pkg.github.com/:_authToken=` in `~/.npmrc`, a classic GitHub token
  with `read:packages` alone, since GitHub Packages takes no fine-grained ones.
  Publishing to npmjs has the `npm` profile of fnox. Plus `YANDEX_TRACKER_MCP_TOKEN` in
  `~/.config/zsh/local.zsh` — the one shell file that is deliberately untracked,
  sourced last by `rc.zsh`. This repo is public, so nothing secret can live in
  it; `local.zsh` is where such exports go instead
- admin access, which `fnox` keeps in the Keychain behind Touch ID. The profiles
  are declared in `~/.config/fnox/config.toml`, the values are the hand-made
  part: `fnox set NAME --global -P PROFILE` asks for one. The everyday logins next
  to them get narrow credentials, made anew for every machine
- `~/.kube`, `~/.docker` and the rest of the client state
- the first launch of OrbStack and 1Password — they will ask for system
  permissions

To check that everything lined up: `mise bootstrap status` — every line there
should read `installed`/`applied`. That covers the declarative parts only; the
hand-made half of this list is checked by `mise doctor project`, which probes
the logins, the ssh key and the npm tokens and prints a hint for
whatever is still missing.

## Commands

```sh
make install                 # the only thing make is for: brew, then mise, then bootstrap

mise bootstrap --yes         # apply the config
mise bootstrap --update --yes  # git pull --ff-only this checkout, then apply
mise bootstrap --dry-run     # see what would change
mise bootstrap status        # state of every declarative part
mise bootstrap --only tools  # apply just one part
mise upgrade                 # update the [tools] half only
mise run upgrade             # update everything: the tools and the brew side
mise run clean               # drop caches, cargo targets and idle agent worktrees
mise run lint                # repo linters from .mise.toml (run it inside this repo)
mise run setup               # git hooks from hk.pkl: pre-push runs the same lint
mise tasks log lint          # saved output of the last lint run
mise tasks history --summary # recent task results and typical durations for this project
mise -C home/.config/nvim run lint        # just the neovim config: stylua
mise doctor project          # check the logins, keys and tokens done by hand
```

The Makefile exists for exactly two things: installing Homebrew and installing
mise with it — the only pieces that cannot install themselves. Everything else
is a mise command.

Task output uses the `prefix` style and is saved for `mise tasks log <task>`.
Each task keeps its most recent output (up to 4 MiB, with secrets redacted by
mise). Tasks that set `raw`, `interactive` or bypass piping with `interleave`
do not save output. Task history is enabled by mise by default and keeps the
last 20 runs per task for each project.

`mise upgrade` is only half an update: it walks `[tools]` and stops there, and
`[bootstrap.packages]` describes the machine at bootstrap time rather than
tracking it afterwards. `mise run upgrade` is the one that updates both halves.

For the brew half it calls `brew upgrade` rather than
`mise bootstrap packages upgrade`. With `homebrew_metadata = true` in
`[bootstrap.brew]`, mise hands every cask it installs over to Homebrew — it
writes the `.metadata` and the install receipt brew expects — so brew upgrades
all of them, and `mise bootstrap packages upgrade` declines each one as
"installed and managed by Homebrew".

CI ([`.github/workflows/main.yml`](.github/workflows/main.yml)) runs
`mise bootstrap --dry-run` on `macos-latest` and then the very same
`mise run lint`, so the lint is described in one place and not duplicated in the
workflow. Neovim has its own tasks in [`home/.config/nvim/mise.toml`](home/.config/nvim/mise.toml), which the
repo lint calls.

## The shell

`~/.zshrc` is generated and holds exactly one line — it sources
[`rc.zsh`](home/.config/zsh/rc.zsh), where the whole config lives, ordering included.
mise creates `.zshrc` itself when it is missing, so nothing has to put one on a
fresh machine: zsh is already the macOS default.

There is no oh-my-zsh framework here, but its plugins are still used. `git`,
`vi-mode` and `eza` are ordinary zsh scripts and get sourced straight out of the
clone — the git aliases (`gst`, `gd`, `gpra`, ...) come from upstream and are not
retyped here. What is skipped is everything around them: themes, `plugins=()`,
`oh-my-zsh.sh`, the updater. That was most of the startup time and none of the
value; the prompt is [starship](home/.config/starship.toml) instead, configured to look like
the `robbyrussell` theme it replaced.

The tradeoff is that `plugins/<name>/<name>.plugin.zsh` is an internal path
rather than a promised interface, and `[bootstrap.repos]` tracks `master`. If an
upstream change ever breaks a plugin, pin `ref` to a tag.

Completions are generated, not tracked. Almost none of the tools in `[tools]`
ship a completion file — each prints one from a subcommand, and the flag differs
per tool. [mise-completions-sync](https://github.com/alltuner/mise-completions-sync)
keeps the table of those flags for 130-odd tools, which is a table this repo then
does not have to keep; it is declared in `[tools]` like everything else and
called from two hooks in `mise.toml`. `postinstall` runs after every
`mise install` or `mise upgrade` and regenerates only what changed;
`[bootstrap.hooks.post-tools]` does the full pass on a fresh machine, at the
first moment the tool itself exists, and installs mise's own `_mise` alongside.

The four tools its registry does not know about — `yc`, `docker-cli`,
`sentry-cli`, `taplo` — are in [`registry.toml`](home/Library/Application%20Support/mise-completions-sync/registry.toml),
which is merged on top of the built-in one. Note that the override is read
through the `dirs` crate, so on macOS it belongs in `~/Library/Application
Support`, not the `~/.local/share` path the upstream README names.

`rc.zsh` itself generates nothing at startup. It puts the two finished
directories on `fpath` before `compinit`: the one misecompsync writes and
`~/.local/share/zsh/site-functions`, where `mise completion zsh --install` puts
`_mise`. They are kept apart so `misecompsync clean` cannot reach the latter.

## What lives where

| `mise.toml` section | What it describes |
|---|---|
| `[tools]` | Languages and CLI utilities. Backends: registry, `npm:`, `gem:`, `pipx:`, `github:`, `http:` |
| `[bootstrap.packages]` | System packages and GUI apps. `brew:`/`brew-cask:` are installed by mise through Homebrew itself |
| `[bootstrap.repos]` | The oh-my-zsh clone, for its plugin files |
| `[dotfiles]` | Symlinks (`~/.config/nvim`, `~/.config/mise/config.toml`, `~/.gitconfig`, `~/.config/starship.toml`, `~/.claude/CLAUDE.md` (also as the `AGENTS.md` of Codex), `~/.config/fnox/config.toml`, `~/.config/zsh/rc.zsh`) and the single `source` line in `.zshrc` |
| `[bootstrap.user]` | Login shell |
| `[bootstrap.hooks.pre-packages]` | Installs Homebrew on macOS before the `brew:` packages |
| `[doctor.checks.*]` | Probes for the accounts the repo cannot install — run by `mise doctor project` |
| `[tasks.upgrade]` | Updates both halves of the machine — `mise upgrade` for `[tools]`, `brew upgrade` for everything Homebrew owns |
| `[tasks.lint]` in `.mise.toml` | `arbitre`, the neovim lint, `taplo`, `typos` and `betterleaks`, run in parallel — the same task locally and in CI. Project-level on purpose: a task in this file would be global |
| `[settings.skills]` | Where the skills of the global tools and mise's own are linked: `~/.agents`, `~/.claude` and the config directory of each `claude-kirill*` account. `mise run upgrade` keeps the links current |
| `[skills]` in `.mise.toml` | The agent skills from mattpocock/skills: fetched by `mise install`, linked into `.agents/skills` and `.claude/skills`, untracked |
| `[tasks.lint]` in `home/.config/nvim/mise.toml` | `stylua --check` over the lua config |

`~/.config/mise` is a symlink to `home/.config/mise` (`--config-dir` above), so the tools are
global and available from any directory. But `mise bootstrap` has to be run
**from `~/dotfiles`**: the sources in `[dotfiles]` are relative, and mise
resolves them against whichever config file it loaded through — from the home
directory that is `~/.config/mise/`, and every source "disappears". Absolute
paths do not help here: then CI breaks, where the repo does not live in
`~/dotfiles`.

To add a tool — a line in `[tools]`, then `mise install`.
### The ssh key

Every machine has a key of its own, made inside the Secure Enclave: it cannot be
copied off the Mac and signs without a prompt. It signs the commits and opens
gitlab.hexlet.io.

```sh
sc_auth create-ctk-identity -l ssh -k p-256-ne -t none
cd "$(mktemp -d)" && ssh-keygen -w /usr/lib/ssh-keychain.dylib -K -N ""
mv id_ecdsa_sk_rk_ssh ~/.ssh/id_enclave && mv id_ecdsa_sk_rk_ssh.pub ~/.ssh/id_enclave.pub
```

Then add `~/.ssh/id_enclave.pub`:

- to GitHub as a **Signing Key** only. An authentication key opens every repository
  of the account, the ones kept from the everyday tokens included
- to gitlab.hexlet.io for authentication and signing
- to `home/.config/git/allowed_signers`, next to the older keys, which still verify
  the older commits

To add a system package — `mise bootstrap packages use brew:foo`.
To pull a changed dotfile into the repo — `mise bootstrap dotfiles add ~/.foo`.
To see what is actually installed right now — `mise ls`.

The repository is public, so `dotfiles add` is the one place a secret could leak
in here: the command copies the whole file. Look at what actually arrived before
committing. Tokens and keys are not kept here and must not be — they belong in
1Password or the Keychain. `user.signingkey` in `.gitconfig` is just a path to a
reference to the key; the public half is in `home/.config/git/allowed_signers` and at
<https://github.com/mokevnin.keys>.

## VIM

[LazyVim](https://www.lazyvim.org/), config in `home/.config/nvim/`.
