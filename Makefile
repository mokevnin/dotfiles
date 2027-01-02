.PHONY: install setup

# The Makefile installs mise, the one piece mise cannot install for itself.
# Everything else is declared in mise.toml, Homebrew included, and the commands are
# mise's own: `mise bootstrap`, `mise upgrade`, `mise run lint` (defined in
# .mise.toml, so it only exists inside this repo).

# A new machine has neither on PATH: ~/.local/bin is where mise goes, and git takes
# its credential helper from the other.
export PATH := $(HOME)/.local/bin:/opt/homebrew/bin:$(PATH)
MISE := $(HOME)/.local/bin/mise

# The official binary: it updates itself, the one from Homebrew cannot. The
# release age is zero to match [settings.self_update] in mise.toml — the default
# of a day could pick a release older than min_version there.
#
# By full path: the make 3.81 of macOS starts a command this simple without a
# shell and looks it up in the PATH it was started with, not the one set above.
# --config-dir links ~/.config/mise to this checkout. Without the link the tools
# are installed, but outside the repo mise knows no version for any of them.
# --from is required with it and has to match the origin of the checkout, which is
# already here, so nothing is cloned.
# --skip-dirty: without it one project with uncommitted changes stops the whole
# run. GIT_TERMINAL_PROMPT: a private repository a new machine cannot read yet is
# skipped, not asked a login for.
install:
	curl -fsSL https://mise.run | MISE_SELF_UPDATE_MINIMUM_RELEASE_AGE=0s MISE_INSTALL_HELP=0 sh
	GIT_TERMINAL_PROMPT=0 $(MISE) bootstrap --skip-dirty --from "$$(git config --get remote.origin.url)" --from-dir $(CURDIR) --config-dir home/.config/mise --yes

# The accounts, after `install`: the GitHub logins in the browser, the private
# repository with the links it declares, the keys of this machine for the secrets in
# it, and the projects it lists. Safe to repeat, and on a new machine it is run twice:
# the secrets open after another machine has let this one in, see its README.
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
