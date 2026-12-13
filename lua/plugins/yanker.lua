-- Prefer the logical (symlink-preserving) path over the resolved true path that
-- nvim_buf_get_name returns after :lcd rewrites the bufname.
local function buf_path()
  local path = require("lib.git_root").buf_path(0)
  if path ~= "" then
    return path
  end
  return require("yanker").buf_path()
end

local function yank(method)
  return function()
    require("yanker")[method](buf_path())
  end
end

return {
  dir = vim.fn.stdpath("config") .. "/plugins/yanker.nvim",
  keys = {
    { "<Leader>yn", yank("name"), desc = "Copy filename" },
    { "<Leader>yp", yank("relative"), desc = "Copy relative path" },
    { "<Leader>yP", yank("absolute"), desc = "Copy absolute path" },
    { "<Leader>yg", yank("git"), desc = "Copy path from git root" },
    {
      "<Leader>yb",
      function()
        require("yanker").buffer()
      end,
      desc = "Copy whole buffer content",
    },
    {
      "<Leader>yd",
      function()
        require("yanker").diagnostic(buf_path())
      end,
      desc = "Copy diagnostic with path:line",
    },
    {
      "<Leader>yM",
      function()
        vim.fn.setreg(
          "+",
          vim.api.nvim_exec2("messages", { output = true }).output
        )
      end,
      desc = "Copy :messages to clipboard",
    },
  },
}
