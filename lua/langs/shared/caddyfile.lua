local M = {}

function M.setup(bufnr)
  require("langs.shared.entry").setup("caddyfile", bufnr, {
    tools = { { bin = "caddy", mise = "caddy" } },
    formatters = { "caddy_fmt" },
    formatter_defs = {
      caddy_fmt = {
        command = "caddy",
        args = { "fmt", "-" },
        stdin = true,
        exit_codes = { 0, 1 },
      },
    },
    each = function(buf)
      vim.bo[buf].commentstring = "# %s"
      require("lib.lazy_ondemand").on_load("vim-caddyfile", function()
        if
          not vim.api.nvim_buf_is_valid(buf)
          or vim.bo[buf].filetype ~= "caddyfile"
        then
          return
        end
        vim.api.nvim_buf_call(buf, function()
          vim.bo.syntax = ""
          vim.bo.syntax = "caddyfile"
          vim.cmd("runtime! indent/caddyfile.vim")
        end)
      end)
    end,
  })
end

return M
