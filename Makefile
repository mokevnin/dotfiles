.PHONY: install setup brew mise

# The Makefile is here for exactly two things: Homebrew and mise, the only
# pieces mise cannot install for itself. Everything else is declared in
# mise.toml, and the commands are mise's own: `mise bootstrap`, `mise upgrade`,
# `mise run lint` (defined in .mise.toml, so it only exists inside this repo).

# On a fresh mac Homebrew's prefix is not on PATH — the installer only prints
# the shellenv line, it never writes it anywhere — and every recipe line below
# is a separate shell that inherits make's environment. Without this `brew` is
# unresolvable. The prefix is derived from the arch rather than probed, because
# at parse time brew does not exist yet. ~/.local/bin is where mise goes, and a
# new machine does not have it on PATH either.
BREW_PREFIX := $(shell [ "$$(uname -m)" = arm64 ] && echo /opt/homebrew || echo /usr/local)
export PATH := $(HOME)/.local/bin:$(BREW_PREFIX)/bin:$(PATH)

# By full path: the make 3.81 of macOS starts a command this simple without a
# shell and looks it up in the PATH it was started with, not the one set above.
# --config-dir links ~/.config/mise to this checkout. Without the link the tools
# are installed, but outside the repo mise knows no version for any of them.
# --from is required with it and has to match the origin of the checkout, which is
# already here, so nothing is cloned.
# --skip-dirty: without it one project with uncommitted changes stops the whole
# run. GIT_TERMINAL_PROMPT: a private repository a new machine cannot read yet is
# skipped, not asked a login for.
install: mise
	GIT_TERMINAL_PROMPT=0 $(HOME)/.local/bin/mise bootstrap --skip-dirty --from "$$(git config --get remote.origin.url)" --from-dir $(CURDIR) --config-dir home/.config/mise --yes

# The accounts, after `install`: the GitHub logins in the browser, the private
# repository with the links it declares, the keys of this machine for the secrets in
# it, and the projects it lists. Safe to repeat, and on a new machine it is run twice:
# the secrets open after another machine has let this one in, see its README.
MISE := $(HOME)/.local/bin/mise
WORKSPACE := $(HOME)/projects/mokevnin/workspace
setup:
	cd / && RUST_LOG=error $(HOME)/.local/share/mise/shims/fnox -c $(HOME)/.config/fnox/leases.toml lease create --all
	GIT_TERMINAL_PROMPT=0 $(MISE) bootstrap repos apply --skip-dirty --yes
	$(MISE) dotfiles apply --yes
	cd / && RUST_LOG=error $(HOME)/.local/share/mise/shims/fnox -c $(HOME)/.config/fnox/leases.private.toml lease create --all
	$(MISE) bootstrap ssh apply --yes
	$(MISE) -C $(WORKSPACE) run --yes join
	$(MISE) -C $(WORKSPACE) run --yes accounts
	@for claude in claude claude-kirill claude-kirill-mokevnin; do \
	  env -u CLAUDE_CONFIG_DIR -u CLAUDECODE PATH="$(PATH):$(HOME)/.local/share/mise/shims" $$claude plugin install mise \
	    --marketplace https://mise.jdx.dev/claude-code/marketplace.json </dev/null || echo "$$claude: no mise plugin"; done
	GIT_TERMINAL_PROMPT=0 $(MISE) bootstrap repos apply --skip-dirty --yes

# The same installer, and the same NONINTERACTIVE=1, as
# [bootstrap.hooks.pre-packages] in mise.toml — that hook covers the path where
# bootstrap is run without the Makefile. Whichever runs first wins and the other
# sees brew and does nothing. NONINTERACTIVE also makes the installer call
# `sudo -n`, which never asks for a password, so `sudo -v` asks for it first.
brew:
	@command -v brew >/dev/null 2>&1 || \
	  { sudo -v && NONINTERACTIVE=1 /bin/bash -c "$$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; }

# The official binary: it updates itself, the one from Homebrew cannot. The
# release age is zero to match [settings.self_update] in mise.toml — the default
# of a day could pick a release older than min_version there.
mise: brew
	curl -fsSL https://mise.run | MISE_SELF_UPDATE_MINIMUM_RELEASE_AGE=0s MISE_INSTALL_HELP=0 sh
