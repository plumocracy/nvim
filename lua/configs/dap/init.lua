-- Per-language support. Each module sets up its adapter/configurations and
-- implements debug_test() and debug_last_test().
local M = {}

local languages = {
  go = require "configs.dap.go",
  rust = require "configs.dap.rust",
}

-- called from the nvim-dap plugin spec once dap is loaded
function M.setup()
  local dap = require "dap"
  local dapui = require "dapui"

  -- base46 highlight groups for dap / dap-ui (compiled from chadrc integrations)
  if not pcall(dofile, vim.g.base46_cache .. "dap") then
    require("base46").compile()
    pcall(dofile, vim.g.base46_cache .. "dap")
  end

  local sign = vim.fn.sign_define
  sign("DapBreakpoint", { text = "●", texthl = "DapBreakpoint" })
  sign("DapBreakpointCondition", { text = "◆", texthl = "DapBreakpointCondition" })
  sign("DapBreakpointRejected", { text = "", texthl = "DapBreakPointRejected" })
  sign("DapLogPoint", { text = "◉", texthl = "DapLogPoint" })
  sign("DapStopped", { text = "→", texthl = "DapStopped", linehl = "DapStoppedLine" })

  dapui.setup()
  require("nvim-dap-virtual-text").setup { commented = true }

  -- open the UI when a session starts; it stays open after the session ends
  -- so output can be inspected, and is only closed with <leader>dus
  dap.listeners.before.attach.dapui_config = dapui.open
  dap.listeners.before.launch.dapui_config = dapui.open

  for _, lang in pairs(languages) do
    lang.setup()
  end
end

local function current_lang()
  local lang = languages[vim.bo.filetype]
  if not lang then
    vim.notify("No test debugging support for filetype '" .. vim.bo.filetype .. "'", vim.log.levels.WARN)
  end
  return lang
end

function M.debug_test()
  local lang = current_lang()
  if lang then
    lang.debug_test()
  end
end

function M.debug_last_test()
  local lang = current_lang()
  if lang then
    lang.debug_last_test()
  end
end

return M
