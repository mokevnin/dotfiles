return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      diagnostics = {
        virtual_text = false,
      },
      servers = {
        tsp_server = {},
        -- default root markers are Gemfile/.git, which starts srb in every ruby
        -- project next to ruby_lsp and rubocop -- only start it where sorbet lives
        sorbet = {
          root_markers = { "sorbet" },
          workspace_required = true,
        },
        autotools_ls = {},
        -- php completion and navigation; mago in conform/nvim-lint does the rest.
        -- Not the lang.php extra: its phpactor needs php, which is not installed,
        -- and it brings phpcs and php-cs-fixer, which would fight mago
        intelephense = {},
        -- spelling in code, the same checker as `typos` from mise.toml. Upstream
        -- only roots it at a typos config, so .git is added for every other repo
        typos_lsp = {
          root_markers = { "typos.toml", "_typos.toml", ".typos.toml", "pyproject.toml", "Cargo.toml", ".git" },
        },
        docker_compose_language_service = {},
        -- mise.toml diagnostics, completion and task navigation, served by the
        -- installed mise itself. Not in nvim-lspconfig or mason, so it is declared
        -- in full; it ignores every toml that is not a mise config
        mise = {
          mason = false,
          cmd = { "mise", "lsp" },
          filetypes = { "toml" },
          root_markers = { "mise.toml" },
        },
        ruby_lsp = {
          mason = false,
          cmd = { "/opt/homebrew/bin/mise", "x", "--", "bundle", "exec", "ruby-lsp" },
          init_options = {
            addonSettings = {
              ["Ruby LSP Rails"] = {
                enablePendingMigrationsPrompt = false,
              },
            },
          },
        },
        -- no vtsls here: the lang.typescript.tsc extra makes tsc the ts_lsp, so
        -- LazyVim never imports the vtsls extra and its settings would be dead code

        -- maintained fork of the abandoned ltex-ls; its languagetool 6.8 no longer
        -- trips the JAXP entity limit that JDK 24+ tightened, so no JVM workaround
        ltex_plus = {
          -- only silences the cosmetic native-access warning from bundled jansi
          cmd_env = {
            JAVA_OPTS = "--enable-native-access=ALL-UNNAMED",
          },
          settings = {
            ltex = {
              language = "ru-RU",
              -- default is "fine", which spams every checked fragment into lsp.log
              ["ltex-ls"] = {
                logLevel = "severe",
              },
            },
          },
        },
      },
    },
  },
}
