local M = {}

M.config = {
  names = {
    ".oxfmtrc.json",
    ".oxfmtrc.jsonc",
    "oxfmt.config.ts",
    "oxfmt.config.mts",
  },
}

function M.has_config(path)
  return require("lib.fallback_config").has_project_config(M.config, path)
end

function M.tool()
  return {
    bin = "oxfmt",
    mise = "npm:oxfmt",
    dependencies = { "node" },
  }
end

return M
