-- dirsv.nvim: preview markdown/files in browser via local dirsv server

return {
  "letientai299/dirsv.nvim",
  cmd = { "Dirsv", "DirsvStop", "DirsvLog" },
  config = function()
    -- Feed dirsv the logical (symlink-preserving) buffer path so files opened
    -- through an escaping symlink (e.g. a worktree's symlinked `.ai/`) are
    -- served under the root they logically belong to. dirsv then launches the
    -- server with --follow-symlinks on demand ("auto"). Falls back to the
    -- resolved true path when git_root has no logical path.
    local dirsv = require("dirsv")
    -- Guard: older installed versions predate setup()/follow-symlinks support.
    if type(dirsv.setup) ~= "function" then
      return
    end
    dirsv.setup({
      follow_symlinks = "auto",
      logical_path = function(bufnr)
        return require("lib.git_root").buf_path(bufnr)
      end,
    })
  end,
}
