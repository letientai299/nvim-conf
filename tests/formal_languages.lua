vim.opt.rtp:prepend(vim.fn.getcwd())
vim.cmd("syntax enable")
dofile("filetype.lua")

local enabled, ensured, attached
package.loaded["lib.lang_registry"] = { add_tools = function() end }
package.loaded["lib.lsp"] = {
  enable = function(name)
    enabled = name
  end,
  reattach = function(buf)
    attached = buf
  end,
}
package.loaded["tool-installer"] = {
  ensure = function(tools, done)
    ensured = tools
    done()
  end,
}

for _, case in ipairs({
  {
    ft = "quint",
    ext = "qnt",
    server = "quint",
    bin = "quint-language-server",
    lines = { "module example {", "  // comment", '  val x = "text"', "}" },
    groups = { "quintDeclaration", "quintComment", "quintString" },
  },
  {
    ft = "alloy",
    ext = "als",
    server = "alloy_ls",
    bin = "alloy",
    lines = { "module example", "  -- comment", '  open "text"', "always" },
    groups = { "alloyDeclaration", "alloyComment", "alloyString" },
  },
}) do
  for _, deferred in ipairs({ true, false }) do
    vim.g.did_very_lazy = not deferred
    enabled, ensured, attached = nil, nil, nil
    local buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_set_current_buf(buf)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, case.lines)
    assert(
      vim.filetype.match({ filename = "sample." .. case.ext }) == case.ft,
      case.ft .. ": detection"
    )
    vim.bo.filetype = case.ft
    dofile("ftplugin/" .. case.ft .. ".lua")
    if deferred then
      assert(enabled == nil and ensured == nil, case.ft .. ": deferral")
      vim.g.did_very_lazy = true
      vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
    end
    assert(enabled == case.server, case.ft .. ": LSP")
    assert(ensured[1].bin == case.bin, case.ft .. ": tool")
    assert(attached == buf, case.ft .. ": reattach")
    assert(vim.bo.commentstring == "// %s", case.ft .. ": comments")
    assert(vim.b.current_syntax == case.ft, case.ft .. ": syntax")
    for line, col in ipairs({ 1, 3, case.ft == "quint" and 11 or 8 }) do
      local group = vim.fn.synIDattr(vim.fn.synID(line, col, 1), "name")
      assert(group == case.groups[line], group)
    end
    if case.ft == "alloy" then
      assert(
        vim.fn.synIDattr(vim.fn.synID(4, 1, 1), "name") == "alloyTemporal",
        "alloy: temporal operators"
      )
    end
    local config = dofile("lsp/" .. case.server .. ".lua")
    assert(config.filetypes[1] == case.ft, case.ft .. ": LSP filetype")
    assert(config.cmd[1] == case.bin, case.ft .. ": LSP command")
    vim.api.nvim_buf_delete(buf, { force = true })
  end
end

print("Formal language checks passed")
