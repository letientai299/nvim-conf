local M = {}

function M.setup(bufnr)
  require("langs.shared.entry").setup("alloy", bufnr, {
    lsp = "alloy_ls",
    tools = { { bin = "alloy", brew = "alloy-analyzer" } },
    each = function(buf)
      vim.bo[buf].commentstring = "// %s"
      vim.bo[buf].syntax = "alloy"
    end,
  })
end

return M
