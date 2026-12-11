local git_root = require("lib.git_root")

local base = vim.fs.normalize(
  vim.uv.fs_realpath(vim.fn.tempname():match("^(.+)/"))
    .. "/nvim-git-root-"
    .. vim.fn.getpid()
)
local main_repo = base .. "/main"
local worktree = base .. "/worktree"
local other_repo = base .. "/other"

local function cleanup()
  vim.fn.delete(base, "rf")
end

local ok, err = pcall(function()
  vim.fn.mkdir(main_repo .. "/.git", "p")
  vim.fn.mkdir(main_repo .. "/.ai/topic", "p")
  vim.fn.mkdir(worktree, "p")
  vim.fn.mkdir(other_repo .. "/.git", "p")

  vim.fn.writefile({ "gitdir: " .. main_repo .. "/.git" }, worktree .. "/.git")
  vim.fn.writefile({ "hello from symlink" }, main_repo .. "/.ai/topic/plan.md")
  vim.fn.writefile({ "other" }, other_repo .. "/file.txt")
  assert(
    vim.uv.fs_symlink(main_repo .. "/.ai", worktree .. "/.ai"),
    "failed to create symlink"
  )

  -- Relative path under symlinked dir stays at worktree git root.
  vim.cmd.cd(worktree)
  vim.cmd.edit(".ai/topic/plan.md")
  local buf1 = vim.api.nvim_get_current_buf()
  assert(vim.fn.getcwd() == worktree, "relative file cwd: " .. vim.fn.getcwd())
  assert(
    git_root.buf_path(buf1) == worktree .. "/.ai/topic/plan.md",
    "logical path: " .. git_root.buf_path(buf1)
  )
  assert(
    vim.api.nvim_buf_get_lines(buf1, 0, -1, false)[1] == "hello from symlink",
    "file content mismatch"
  )

  -- Switching away and back preserves worktree git root.
  vim.cmd.edit(other_repo .. "/file.txt")
  assert(vim.fn.getcwd() == other_repo, "other repo cwd: " .. vim.fn.getcwd())
  vim.api.nvim_set_current_buf(buf1)
  assert(
    vim.fn.getcwd() == worktree,
    "cwd after switching back: " .. vim.fn.getcwd()
  )

  -- Absolute path under symlinked dir from another cwd stays at worktree root.
  vim.cmd.cd(other_repo)
  vim.cmd.edit(worktree .. "/.ai/topic/plan.md")
  assert(vim.fn.getcwd() == worktree, "abs file cwd: " .. vim.fn.getcwd())

  -- :GitRoot uses logical path, and falls back to cwd in unnamed buffers.
  vim.cmd.cd(other_repo)
  vim.cmd("GitRoot")
  assert(vim.fn.getcwd() == worktree, ":GitRoot cwd: " .. vim.fn.getcwd())

  vim.cmd.enew()
  vim.cmd.cd(worktree .. "/.ai/topic")
  vim.cmd("GitRoot")
  assert(
    vim.fn.getcwd() == main_repo or vim.fn.getcwd() == worktree,
    ":GitRoot unnamed cwd: " .. vim.fn.getcwd()
  )
  vim.cmd.cd(other_repo)
  vim.cmd("GitRoot")
  assert(
    vim.fn.getcwd() == other_repo,
    ":GitRoot unnamed fallback: " .. vim.fn.getcwd()
  )

  -- Oil preserves symlinked directory path and keeps worktree git root.
  require("lazy").load({ plugins = { "oil.nvim" } })
  local oil = require("oil")
  oil.open(worktree .. "/.ai/topic")
  assert(
    vim.wait(1500, function()
      return vim.startswith(vim.api.nvim_buf_get_name(0), "oil://")
    end),
    "oil buffer did not open"
  )
  assert(
    oil.get_current_dir() == worktree .. "/.ai/topic/",
    "oil dir resolved symlink: " .. tostring(oil.get_current_dir())
  )
  assert(vim.fn.getcwd() == worktree, "oil cwd: " .. vim.fn.getcwd())

  local files = require("oil.adapters.files")
  local dir_url, file_path, missing_dir_url
  files.normalize_url("oil://" .. worktree .. "/.ai", function(u)
    dir_url = u
  end)
  files.normalize_url("oil://" .. worktree .. "/.ai/topic/plan.md", function(p)
    file_path = p
  end)
  files.normalize_url("oil://" .. worktree .. "/.ai/new.lua/", function(u)
    missing_dir_url = u
  end)
  assert(
    vim.wait(1000, function()
      return dir_url ~= nil and file_path ~= nil and missing_dir_url ~= nil
    end),
    "normalize_url timed out"
  )
  assert(dir_url == "oil://" .. worktree .. "/.ai/", "dir_url: " .. dir_url)
  assert(
    file_path == worktree .. "/.ai/topic/plan.md",
    "file_path: " .. file_path
  )
  assert(
    missing_dir_url == "oil://" .. worktree .. "/.ai/new.lua/",
    "missing_dir_url: " .. missing_dir_url
  )
end)

cleanup()
assert(ok, err)
print("git_root_symlink passed")
