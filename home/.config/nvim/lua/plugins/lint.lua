-- A project with .custom-gcl.yml builds its own golangci-lint (`golangci-lint custom`) because
-- .golangci.yml loads module plugins the stock binary does not have ("plugin not found").
-- Returns the configured binary path, or nil when the buffer is not in such a project.
local function custom_gcl(dirname)
  local config = vim.fs.find({ ".custom-gcl.yml", ".custom-gcl.yaml" }, { path = dirname, upward = true })[1]
  if not config then
    return nil
  end
  local name, destination = "custom-gcl", "."
  for _, line in ipairs(vim.fn.readfile(config)) do
    name = line:match("^name:%s*['\"]?([^'\"%s#]+)") or name
    destination = line:match("^destination:%s*['\"]?([^'\"%s#]+)") or destination
  end
  return vim.fs.normalize(vim.fs.joinpath(vim.fs.dirname(config), destination, name))
end

local function arbitre_diagnostics(output)
  if output == "" then
    return {}
  end
  local severity = vim.diagnostic.severity
  local levels = { error = severity.ERROR, warn = severity.WARN, info = severity.INFO }
  return vim.tbl_map(function(item)
    return {
      lnum = item.line - 1,
      end_lnum = item.end_line - 1,
      col = item.column - 1,
      end_col = item.end_column, -- inclusive in the JSON, exclusive in nvim
      severity = levels[item.severity] or severity.WARN,
      source = "arbitre",
      code = item.id,
      message = item.message,
    }
  end, vim.json.decode(output))
end

return {
  {
    "mfussenegger/nvim-lint",
    opts = {
      linters_by_ft = {
        -- conform only rewrites the file, so the diagnostics come from here;
        -- mago comes from mise.toml, it is not in the mason registry
        php = { "mago_lint", "mago_analyze" },
        -- these files get no filetype of their own, the condition below narrows it
        yaml = { "arbitre" },
      },
      linters = {
        -- the successor to jactionlint, not in nvim-lint; comes from mise.toml
        arbitre = {
          cmd = "arbitre",
          stdin = true,
          args = {
            "--format",
            "json",
            "--stdin-filename",
            function()
              return vim.api.nvim_buf_get_name(0)
            end,
            "-",
          },
          ignore_exitcode = true,
          parser = arbitre_diagnostics,
          condition = function(ctx)
            return ctx.filename:find("/%.github/workflows/[^/]+$") ~= nil
              or ctx.filename:find("/%.github/dependabot%.ya?ml$") ~= nil
              or ctx.filename:find("/action%.ya?ml$") ~= nil
          end,
        },
        golangcilint = {
          cmd = function()
            return custom_gcl(vim.fn.expand("%:p:h")) or "golangci-lint"
          end,
          -- until the project's binary is built the stock one only fails, so stay quiet;
          -- a file outside the cwd (the stdlib or a module opened by gd) is not the project's
          condition = function(ctx)
            if not vim.startswith(ctx.filename, vim.fn.getcwd() .. "/") then
              return false
            end
            local bin = custom_gcl(ctx.dirname)
            return bin == nil or vim.fn.executable(bin) == 1
          end,
        },
      },
    },
  },
}
