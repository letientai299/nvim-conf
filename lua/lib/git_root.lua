-- Logical buffer paths and git root lookup preserving symlinks.
local M = {}

local function is_abs_path(path)
  return path:sub(1, 1) == "/"
    or path:sub(1, 1) == "~"
    or path:match("^%a:[/\\]") ~= nil
end

function M.logical_cwd()
  local cwd = vim.fn.getcwd()
  local pwd = vim.env.PWD
  if pwd and pwd ~= "" and vim.uv.fs_realpath(pwd) == cwd then
    return vim.fs.normalize(pwd)
  end
  return cwd
end

function M.normalize_path(path)
  if not path or path == "" then
    return ""
  end
  if not is_abs_path(path) then
    path = vim.fs.joinpath(M.logical_cwd(), path)
  end
  return vim.fs.normalize(path)
end

function M.buf_path(buf)
  buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
  if not vim.api.nvim_buf_is_valid(buf) then
    return ""
  end

  local real = vim.api.nvim_buf_get_name(buf)
  if real == "" then
    return ""
  end

  if vim.startswith(real, "oil://") then
    return M.normalize_path(real:sub(#"oil://" + 1))
  end

  if real:find("://", 1, true) then
    return ""
  end

  local cached = vim.b[buf].logical_path_info
  if cached and cached.real == real then
    return cached.raw
  end

  local raw = vim.fn.bufname(buf)
  if raw == "" or raw:find("://", 1, true) then
    return real
  end

  local logical = M.normalize_path(raw)
  -- Cache before :cd/:lcd rewrites bufname from resolved b_ffname.
  vim.b[buf].logical_path_info = { raw = logical, real = real }
  return logical
end

function M.find(buf)
  local path = M.buf_path(buf)
  if path == "" then
    return nil
  end
  return vim.fs.root(path, ".git")
end

return M
