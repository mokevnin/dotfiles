# dotfiles

The whole machine is described declaratively in a single file — [`mise.toml`](mise.toml), a symlink to [`home/.config/mise/config.toml`](home/.config/mise/config.toml). Everything that lands in `$HOME` lives under `home/` at the path it has there; the repo root holds only what belongs to the repo itself.
macOS only.
The oldest mise that works is `min_version` in that file.
It is applied by [`mise bootstrap`](https://mise.jdx.dev/bootstrap.html): system
packages, git repos, dotfile symlinks, login shell and tools.

## A new mac, from scratch

Four steps. You will be asked for a password twice — that is normal, it is
spelled out below where.

### 1. Xcode Command Line Tools

On a clean macOS `git` and `make` are stubs, so the very first command pops up
the GUI installer. Better to launch it up front and wait:

```sh
xcode-select --install
```

### 2. Clone over https

There are no ssh keys on a new machine yet, so not `git@`:

```sh
git clone https://github.com/mokevnin/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

It stays on https: `.gitconfig` turns the ssh addresses of GitHub into https ones.

### 3. Run it

```sh
make install
```

`make install` = install Homebrew, install mise, and run `mise bootstrap
--yes` with the `--config-dir` that links `~/.config/mise` to the repo. Nothing has to be on the machine beforehand. Run it **from
`~/dotfiles`** — why, is explained below in "What lives where". The `--yes` flag
is also what keeps mise from asking whether you trust the config.

No GitHub token is needed: mise takes the versions and the attestations from its
own host, [mise-versions](https://mise-versions.jdx.dev), and the archives do not
count against the API limit. The logins come after the install, see
[below](#what-is-left-to-do-by-hand). Only when that host is down does mise ask
`api.github.com`, where anonymous access gets 60 requests per hour. On a `403` or
`429` run `make install` again later: what is installed is skipped.

What happens, in order:

| | |
|---|---|
| `brew` target | installs Homebrew if it is missing — **asks for a password** |
| `mise` target | the official binary from [mise.run](https://mise.run), into `~/.local/bin`. It updates itself once a day, see `[settings.self_update]` |
| `pre-packages` hook | the same Homebrew installer, for the case where bootstrap is run without the Makefile. Here brew already exists, so that part does nothing. It also installs the one cask mise cannot, `yandex-cloud-cli` |
| `[bootstrap.packages]` | brew formulae and casks, GUI apps included. `pkg` casks (`zoom`, `nordvpn`, `session-manager-plugin`) go through `installer(8)` and **ask for a password** |
| `[bootstrap.directories]` | creates `~/Downloads/Screenshots`, the folder the screenshot preference below points at. macOS does not create it, and a screenshot taken into a missing folder goes nowhere |
| `[bootstrap.repos]` | clones oh-my-zsh — only its plugin files are used — and the private [workspace](#the-private-half), which is skipped while there is no access to it |
| `[dotfiles]` | symlinks the files under `home/` to their places in `$HOME`, and writes the one line of `.zshrc` that sources `rc.zsh` |
| `[bootstrap.user]` | login shell set to `/bin/zsh`. macOS has shipped zsh as the default since Catalina, so on a stock mac this is already true and nothing happens — the line is here to state it, not to change it |
| `[bootstrap.settings.macos]` | the preferences that were changed on this machine by hand: Dock on the left and hidden, tap to click, dragging with three fingers, Caps Lock as Control, the U.S. and Russian layouts, every text substitution off, screenshots into `~/Downloads/Screenshots`. Only these — anything still at the macOS default is deliberately not declared. Dock is restarted right away; the trackpad, Caps Lock and the layouts may need a new login |
| `mise install` | the whole toolset. The longest part |

If mise is already on the machine, steps 2–3 collapse into a single command:

```sh
mise bootstrap --from https://github.com/mokevnin/dotfiles.git --from-dir ~/dotfiles --config-dir home/.config/mise --yes
```

### 4. A new shell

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
- the short-lived GitHub tokens, for the owners in `~/.config/fnox/leases.toml`: each
  has a GitHub App of its own with the device flow on, installed on chosen
  repositories. `fnox set LEASE_CACHE_KEY` with `-c ~/.config/fnox/leases.toml` takes
  the secret half of a new `age-keygen -pq=false` key, its public half goes to
  `recipients`, and `fnox -c ~/.config/fnox/leases.toml lease create OWNER` logs in. Such
  an owner also needs a section in `.gitconfig`, like the one of `getsphericon`
- the login `gh` falls back to outside a repository:
  `fnox get MOKEVNIN -P github | gh auth login --with-token`. Not through the
  browser: that token is broader than needed
- the login of `glab`, after the `gitlab-admin` token below is in place:
  `fnox exec -P gitlab-admin -- ~/dotfiles/home/.config/fnox/glab-everyday.sh`
- logins: claude, codex
- the mise plugin of Claude Code, once per account: plugins live in the config
  directory of each one, so repeat it with the `claude-kirill*` wrappers. It gives
  the agent's shell commands the tools and `[env]` of the project they run in:
  `claude plugin install mise --marketplace https://mise.jdx.dev/claude-code/marketplace.json`
- tokens: `//npm.pkg.github.com/:_authToken=` in `~/.npmrc`, a classic GitHub token
  with `read:packages` alone, since GitHub Packages takes no fine-grained ones.
  Publishing to npmjs has the `npm` profile of fnox. The rest goes to
  `~/.config/zsh/local.zsh` — the one shell file that is deliberately untracked,
  sourced last by `rc.zsh`. This repo is public, so nothing secret can live in
  it; `local.zsh` is where such exports go instead
- admin access, which `fnox` keeps in the Keychain behind Touch ID. The profiles
  are declared in `~/.config/fnox/config.toml`, the values are the hand-made
  part: `fnox set NAME --global -P PROFILE` asks for one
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
mise run upgrade             # update everything: mise, the tools and the brew side
mise run clean               # drop global caches, unused versions and old logs
mise run lint                # repo linters from .mise.toml (run it inside this repo)
mise run setup               # git hooks from hk.pkl: pre-push runs the same lint
mise tasks log lint          # saved output of the last lint run
mise tasks history --summary # recent task results and typical durations for this project
mise -C home/.config/nvim run lint        # just the neovim config: stylua
mise doctor project          # check the logins, keys and tokens done by hand
```

The Makefile exists for exactly two things: installing Homebrew and installing
mise — the only pieces that cannot install themselves. Everything else
is a mise command.

Task output uses the `prefix` style and is saved for `mise tasks log <task>`.
Each task keeps its most recent output (up to 4 MiB, with secrets redacted by
mise). Tasks that set `raw`, `interactive` or bypass piping with `interleave`
do not save output. Task history is enabled by mise by default and keeps the
last 20 runs per task for each project.

`mise upgrade` is only half an update: it walks `[tools]` and stops there, and
`[bootstrap.packages]` describes the machine at bootstrap time rather than
tracking it afterwards. `mise run upgrade` is the one that updates both halves,
and mise itself.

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
[`.zshenv`](home/.zshenv) holds the one option that scripts and agents need too.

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

Completions come from mise: in an activated shell it registers those of its tools
and asks the version active in the current directory for the script on the first
Tab. The tools its registry does not cover are in `[completions]` of the config;
`hyperfine` and `zoxide` ship theirs as files, which `rc.zsh` puts on `fpath`
next to mise's own `_mise`. Nothing is generated at startup or after an upgrade.

## What lives where

| `mise.toml` section | What it describes |
|---|---|
| `[tools]` | Languages and CLI utilities. Backends: registry, `npm:`, `gem:`, `pipx:`, `github:`, `http:` |
| `[bootstrap.packages]` | System packages and GUI apps. `brew:`/`brew-cask:` are installed by mise through Homebrew itself |
| `[bootstrap.repos]` | The oh-my-zsh clone, for its plugin files, and the private `workspace` |
| `[dotfiles]` | Symlinks from `$HOME` to the files under `home/`, and the single `source` line in `.zshrc` |
| `[bootstrap.user]` | Login shell |
| `[bootstrap.hooks.pre-packages]` | Installs Homebrew on macOS before the `brew:` packages, and `yandex-cloud-cli` through it |
| `[doctor.checks.*]` | Probes for the accounts the repo cannot install — run by `mise doctor project` |
| `[tasks.upgrade]` | Updates mise and both halves of the machine — `mise upgrade` for `[tools]`, `brew upgrade` for everything Homebrew owns |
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
To add a system package — `mise bootstrap packages use brew:foo`.
To pull a changed dotfile into the repo — `mise bootstrap dotfiles add ~/.foo`.
To see what is actually installed right now — `mise ls`.

The repository is public, so `dotfiles add` is the one place a secret could leak
in here: the command copies the whole file. Look at what actually arrived before
committing. Tokens and keys are not kept here and must not be — they belong in
the password manager or the Keychain. `user.signingkey` in `.gitconfig` is just a path to a
reference to the key; the public half is in `home/.config/git/allowed_signers` and at
<https://github.com/mokevnin.keys>.

## The private half

What should not be public is in a private repository, `workspace`: for now the
list of projects to clone. It is an ordinary mise config, and
`home/.config/mise/conf.d/workspace` is a link to its clone, so mise reads it as a
part of the global one. While the clone is not there the link leads nowhere and
mise passes over it.

On a new machine the first `make install` therefore goes without it. Once GitHub
lets the machine in, run `make install` twice: the first run clones `workspace`,
the second one the projects it lists. To add a project — a line there, then
`mise bootstrap repos apply --skip-dirty`. An existing clone is never pulled or
changed.

## The ssh key

Every machine has two keys of its own, made inside the Secure Enclave: they cannot
be copied off the Mac. `id_enclave` signs the commits, `id_enclave_gitlab` opens GitLab
and asks for Touch ID on every use.

```sh
sc_auth create-ctk-identity -l ssh -k p-256-ne -t none
sc_auth create-ctk-identity -l gitlab -k p-256-ne -t bio
cd "$(mktemp -d)" && ssh-keygen -w /usr/lib/ssh-keychain.dylib -K -N ""
mv id_ecdsa_sk_rk_ssh ~/.ssh/id_enclave && mv id_ecdsa_sk_rk_ssh.pub ~/.ssh/id_enclave.pub
mv id_ecdsa_sk_rk_gitlab ~/.ssh/id_enclave_gitlab && mv id_ecdsa_sk_rk_gitlab.pub ~/.ssh/id_enclave_gitlab.pub
```

Then add `~/.ssh/id_enclave.pub`, for signing only:

- to GitHub as a **Signing Key**, git goes there over https
- to GitLab with the usage type **Signing**
- to `home/.config/git/allowed_signers`, next to the older keys, which still verify
  the older commits

and `~/.ssh/id_enclave_gitlab.pub` to GitLab with the usage type **Authentication**.

## VIM

[LazyVim](https://www.lazyvim.org/), config in `home/.config/nvim/`.
