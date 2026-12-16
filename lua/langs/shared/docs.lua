local M = {}

local fc = require("lib.fallback_config")
local rumdl = require("lib.rumdl")

local MERMAID_TOOL = {
  bin = "mmdc",
  script = "install-mmdc.sh",
  dependencies = { "node", "pnpm" },
}

local mmdc_seen = vim.fn.executable("mmdc") == 1

local function reset_snacks_image(image)
  if not package.loaded["snacks.image.convert"] then
    return
  end
  -- Reset cached missing mmdc state.
  image.doc.hover_close()
  local attached = {}
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(b) and vim.b[b].snacks_image_attached then
      image.placement.clean(b)
      attached[#attached + 1] = b
    end
  end
  image.image.clear()
  package.loaded["snacks.image.convert"] = nil
  rawset(image, "convert", nil)

  local current = vim.api.nvim_get_current_buf()
  for _, b in ipairs(attached) do
    local inline_group = "snacks.image.inline." .. b
    if vim.fn.exists("#" .. inline_group .. "#BufWinEnter") == 1 then
      vim.api.nvim_exec_autocmds(
        "BufWinEnter",
        { group = inline_group, buffer = b }
      )
    elseif b == current and vim.fn.exists("#snacks.image.doc." .. b) == 1 then
      vim.schedule(image.doc.hover)
    end
  end
end

local function attach_snacks_image(bufnr, opts)
  if
    not bufnr
    or not vim.api.nvim_buf_is_valid(bufnr)
    or vim.g.started_by_firenvim
    or #vim.api.nvim_list_uis() == 0
  then
    return
  end

  local force = opts and opts.force or false
  local ondemand = require("lib.lazy_ondemand")
  ondemand.on_load("snacks.nvim", function()
    if not vim.api.nvim_buf_is_valid(bufnr) then
      return
    end
    local image = require("snacks").image
    if (force or not mmdc_seen) and vim.fn.executable("mmdc") == 1 then
      mmdc_seen = true
      reset_snacks_image(image)
    end
    image.setup()
    image.doc.attach(bufnr)
  end)

  if not package.loaded["snacks"] then
    require("lazy").load({ plugins = { "snacks.nvim" } })
  end
end

function M.markdown(bufnr)
  require("langs.shared.entry").setup("markdown", bufnr, {
    tools = {
      { bin = "marksman", mise = "marksman" },
      MERMAID_TOOL,
      require("lib.prettier").tool(),
      require("lib.oxfmt").tool(),
      rumdl.tool(),
    },
    lsp = { "marksman", "rumdl" },
    formatter_fts = { "markdown", "markdown.mdx", "quarto" },
    formatter_defs = {
      oxfmt = {
        condition = function(_, ctx)
          return require("lib.oxfmt").has_config(ctx.dirname)
        end,
      },
      rumdl_fix = {
        command = "rumdl",
        args = function(_, ctx)
          local args = { "check", "--fix", "--fail-on", "never" }
          if not fc.has_project_config(rumdl.fallback_spec, ctx.dirname) then
            -- The formatter owns wrapping without project rules.
            vim.list_extend(args, { "--unfixable", "MD013" })
          end
          vim.list_extend(args, fc.flags(rumdl.fallback_spec, ctx.dirname))
          vim.list_extend(args, { "--", "$FILENAME" })
          return args
        end,
        stdin = false,
      },
    },
    formatters = { "oxfmt", "prettier", "rumdl_fix" },
    on_tools_ready = attach_snacks_image,
  })

  if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end

  require("lib.notebook").setup(bufnr)

  -- :Md2cb — convert the whole buffer (or the visual selection) to rich text
  -- and put it on the clipboard via the `md2cb` CLI, for pasting into Teams,
  -- Slack, docs, etc. https://github.com/letientai299/md2cb
  vim.api.nvim_buf_create_user_command(bufnr, "Md2cb", function(opts)
    local first, last = 0, -1
    if opts.range > 0 then
      first, last = opts.line1 - 1, opts.line2
    end
    local text =
      table.concat(vim.api.nvim_buf_get_lines(bufnr, first, last, false), "\n")
    vim.system({ "md2cb" }, { stdin = text }, function(result)
      vim.schedule(function()
        if result.code == 0 then
          vim.notify(
            "md2cb: rich text copied to clipboard",
            vim.log.levels.INFO
          )
        else
          local msg = result.stderr and result.stderr:gsub("%s+$", "") or ""
          vim.notify("md2cb failed: " .. msg, vim.log.levels.ERROR)
        end
      end)
    end)
  end, {
    range = true,
    desc = "Convert markdown (buffer or selection) to rich text clipboard via md2cb",
  })
end

function M.mdx(bufnr)
  require("langs.shared.entry").setup("mdx", bufnr, {
    tools = {
      {
        bin = "mdx-language-server",
        mise = "npm:@mdx-js/language-server",
        dependencies = { "node" },
      },
      MERMAID_TOOL,
      require("lib.prettier").tool(),
    },
    lsp = "mdx_analyzer",
    formatter_fts = "mdx",
    formatters = { "prettier" },
    once = function()
      vim.treesitter.language.register("markdown", "mdx")
    end,
    on_tools_ready = attach_snacks_image,
  })
end

return M
