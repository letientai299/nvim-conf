local M = {}

function M.setup(bufnr)
  require("langs.shared.entry").setup("quint", bufnr, {
    lsp = "quint",
    tools = {
      {
        bin = "quint-language-server",
        mise = "npm:@informalsystems/quint-language-server[allow_low_downloads=true]",
        dependencies = { "node" },
      },
    },
    each = function(buf)
      vim.bo[buf].commentstring = "// %s"
      vim.bo[buf].syntax = "quint"
    end,
  })
end

return M
