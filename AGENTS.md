# Working in this repository

The rules for agents live in this file, not in an agent's memory: when the user states a lasting one, add it here.

- **Ship straight to `main`**: commit and push, no branch and no pull request. The `pull_request` trigger in `.github/workflows/main.yml` stays, it serves outside contributors and dependabot.
- **Everything a machine needs is automated**: `make install` and `make setup` bring a new Mac to the same state, and a repeated run is safe. Whatever is fixed or set up by hand goes there in the same change; a step stays in the README only when nothing but a person can do it.
- **One check that proves the change works, then stop.** After a successful push the work is done, CI and git state included.
- **English in the repository**: commits, README, comments. The repository is public. Talk to the user in their language.
- **Keep access details out of the text**: the repository is public, so comments, docs and commit messages do not say which account is an administrator of what, or which protection is missing where. A name or a scope stays only where the config does not work without it.
- **What is not public goes to the private repository**, `workspace` in `[bootstrap.repos]`: emails, private servers, organizations and projects, logins and what they open. Here stays only what a new machine needs before it can clone it.
- **Show outgoing text verbatim**: when a pull request, an issue or a comment needs the user's approval, show the English text itself, not a summary of it.
- **Describe the user's tools in general words** in instructions and README, and point to the config that has the specifics. A name belongs where the config does not work without it.
- **Neovim stays free of AI plugins**, the LazyVim `ai.*` extras included: they slow the editor down, and agents run in the terminal.
