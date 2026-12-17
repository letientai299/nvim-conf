vim.opt.rtp:prepend(vim.fn.getcwd() .. "/plugins/kitty-send.nvim")
local sock_path = "/tmp/kitty-send-test-" .. vim.fn.getpid() .. ".sock"
pcall(vim.uv.fs_unlink, sock_path)
local server = assert(vim.uv.new_pipe(false))
assert(server:bind(sock_path))
local frames = {}
local sent = {}
assert(server:listen(16, function(err)
  assert(not err, err)
  local client = assert(vim.uv.new_pipe(false))
  assert(server:accept(client))
  local chunks = {}
  client:read_start(function(read_err, chunk)
    assert(not read_err, read_err)
    if chunk then
      chunks[#chunks + 1] = chunk
      return
    end
    client:close()
    local raw = table.concat(chunks)
    for body in raw:gmatch("\27P@kitty%-cmd([^\27]+)\27\\") do
      local decoded = vim.json.decode(body)
      frames[#frames + 1] = decoded
      local b64 = decoded.payload.data:match("^base64:(.*)$")
      assert(b64, "Expected base64 send-text payload")
      sent[#sent + 1] = vim.base64.decode(b64)
    end
  end)
end))
vim.env.KITTY_LISTEN_ON = "unix:" .. sock_path
vim.env.KITTY_WINDOW_ID = "1"
local original_system = vim.system
local original_select = vim.ui.select
local selected, activated, errors = {}, {}, {}
local missing, fail, plain, cancel = false, false, false, false
local processes = { { pid = 123, cmdline = { "tmux", "-L", "test" } } }
vim.notify = function(msg, level)
  if level == vim.log.levels.ERROR then
    errors[#errors + 1] = msg
  end
end
vim.ui.select = function(items, opts, callback)
  selected[#selected + 1] = opts.prompt
  callback(not cancel and items[#items] or nil)
end
vim.system = function(cmd, opts)
  local result = { code = 0, stdout = "", stderr = "" }
  if cmd[1] == "tmux" then
    assert(cmd[2] == "-L" and cmd[3] == "test", "Wrong tmux server")
    if cmd[4] == "list-clients" then
      result.stdout = "999\t%9\t/dev/other\n123\t%1\t/dev/test\n"
    elseif cmd[4] == "list-panes" then
      result.stdout = missing and "%1\t0\tzsh\n"
        or "%1\t0\tzsh\n%2\t1\tpython\n"
    elseif cmd[4] == "list-commands" then
      result.stdout = "display-panes [-t target-pane]"
    elseif cmd[4] == "display-panes" then
      assert(cmd[6] == "%1", "Wrong overlay target")
    elseif cmd[4] == "display-message" or cmd[4] == "set-option" then
      result.stdout = ""
    elseif cmd[4] == "show-options" then
      result.stdout = cancel and "" or "%2\n"
    elseif cmd[4] == "select-pane" then
      activated[#activated + 1] = cmd[6]
      result.code = fail and 1 or 0
    else
      error("Unexpected tmux command")
    end
  elseif cmd[5] == "ls" then
    result.stdout = vim.json.encode({
      {
        tabs = {
          {
            windows = {
              { id = 1 },
              {
                id = 2,
                title = "shell",
                foreground_processes = plain and {} or processes,
              },
              { id = 3, title = "other" },
            },
          },
        },
      },
    })
  elseif cmd[5] == "select-window" then
    result.stdout = "2"
  elseif cmd[5] == "send-text" then
    sent[#sent + 1] = opts and opts.stdin or cmd[#cmd]
  elseif cmd[5] == "focus-window" then
    result.stdout = ""
  else
    error("Unexpected Kitty command")
  end
  return {
    wait = function()
      return result
    end,
  }
end
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "print('hello')", "" })
local plugin = require("kitty-send")
plugin.send({})
assert(#selected == 0, "Tmux used a list picker")
assert(
  vim.wait(1000, function()
    return #sent == 2
  end, 5),
  "Timed out waiting for socket frames"
)
assert(
  activated[1] == "%2" and sent[1] == "print('hello')" and sent[2] == "\r",
  "Wrong pane or payload"
)
assert(
  frames[1].cmd == "send-text"
    and frames[1].payload.bracketed_paste == "auto"
    and frames[2].payload.bracketed_paste == "disable",
  "Wrong bracketed paste mode"
)
for _, f in ipairs(frames) do
  assert(f.payload.data ~= "base64:", "Unexpected empty EOF frame")
end
plugin.send({ bang = true })
assert(#selected == 0 and activated[2] == "%2", "Bang lost tmux target")
missing = true
plugin.send({ bang = true })
assert(activated[3] == "%1", "Stale target fallback failed")
missing = false
cancel = true
assert(
  vim.wait(1000, function()
    return #sent == 6
  end, 5),
  "Timed out waiting for bang frames"
)
local count = #sent
plugin.send({ fargs = { "2" } })
assert(#sent == count, "Cancellation sent input")
cancel = false
fail = true
plugin.send({ fargs = { "2" } })
assert(#sent == count and #errors == 1, "Selection failure sent input")
fail = false
plain = true
plugin.send({ fargs = { "2" } })
assert(
  vim.wait(1000, function()
    return #sent == count + 2
  end, 5),
  "Plain Kitty delivery failed"
)
plugin.setup({ picker = "select" })
plugin.send({})
assert(selected[#selected] == "Send to Kitty pane:", "Kitty picker missing")
server:close()
pcall(vim.uv.fs_unlink, sock_path)
vim.system = original_system
vim.ui.select = original_select
print("Kitty send tests passed")
