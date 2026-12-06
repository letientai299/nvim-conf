vim.opt.rtp:prepend(vim.fn.getcwd())

local spec
package.loaded["langs.shared.entry"] = {
  setup = function(_, _, opts)
    spec = opts
  end,
}
require("langs.shared.docs").markdown()

local prettier = require("plugins.conform").opts().formatters.prettier
local root = vim.fn.tempname()
vim.fn.mkdir(root .. "/.git", "p")
vim.fn.mkdir(root .. "/docs", "p")
local ctx = { buf = vim.api.nvim_get_current_buf(), dirname = root .. "/docs" }
vim.bo[ctx.buf].filetype = "markdown"

local function check_formatters(oxfmt, fallback)
  assert(spec.formatter_defs.oxfmt.condition(nil, ctx) == oxfmt)
  assert(prettier.condition(nil, ctx) == fallback)
end

check_formatters(false, true)
vim.fn.writefile({ "" }, root .. "/.rumdl.toml")
check_formatters(false, false)
vim.fn.delete(root .. "/.rumdl.toml")

for _, name in ipairs(require("lib.oxfmt").config.names) do
  vim.fn.writefile({ "" }, root .. "/" .. name)
  for _, ft in ipairs({ "markdown", "markdown.mdx", "quarto" }) do
    vim.bo[ctx.buf].filetype = ft
    check_formatters(true, false)
  end
  vim.fn.writefile({ "" }, root .. "/.rumdl.toml")
  check_formatters(true, false)
  vim.fn.delete(root .. "/.rumdl.toml")
  vim.fn.delete(root .. "/" .. name)
end

vim.bo[ctx.buf].filetype = "typescript"
assert(prettier.condition(nil, ctx))
assert(vim.deep_equal(spec.formatters, { "oxfmt", "prettier", "rumdl_fix" }))
vim.fn.delete(root, "rf")
print("Markdown formatter checks passed")
