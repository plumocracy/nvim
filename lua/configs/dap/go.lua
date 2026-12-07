-- Go debugging via delve, provided by nvim-dap-go
local M = {}

function M.setup()
  require("dap-go").setup()
end

function M.debug_test()
  require("dap-go").debug_test()
end

function M.debug_last_test()
  require("dap-go").debug_last_test()
end

return M
