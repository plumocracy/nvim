-- Rust debugging via codelldb (installed with mason).
-- The test under the cursor is found by asking rust-analyzer for its runnables,
-- then the test binary is built with cargo and launched under the debugger.
local M = {}

local last_test

-- Runs `cargo <args> --message-format=json` asynchronously and calls
-- on_done(executables) with the paths of the produced binaries.
local function cargo_build(args, cwd, env, on_done)
  local cmd = vim.list_extend({ "cargo" }, args)
  table.insert(cmd, "--message-format=json")
  vim.notify("Building: " .. table.concat(cmd, " "))

  vim.system(cmd, { cwd = cwd, env = env, text = true }, function(res)
    vim.schedule(function()
      if res.code ~= 0 then
        vim.notify("cargo build failed:\n" .. (res.stderr or ""), vim.log.levels.ERROR)
        return
      end

      local executables = {}
      for line in res.stdout:gmatch "[^\n]+" do
        local ok, msg = pcall(vim.json.decode, line)
        if ok and msg.reason == "compiler-artifact" and type(msg.executable) == "string" then
          table.insert(executables, msg.executable)
        end
      end
      on_done(executables)
    end)
  end)
end

-- Picks one item, prompting only when there is more than one.
local function pick(items, prompt, on_choice)
  if #items == 0 then
    vim.notify("cargo produced no executables", vim.log.levels.ERROR)
  elseif #items == 1 then
    on_choice(items[1])
  else
    vim.ui.select(items, { prompt = prompt }, function(choice)
      if choice then
        on_choice(choice)
      end
    end)
  end
end

local function launch_config(name, program, args, cwd)
  return {
    name = name,
    type = "codelldb",
    request = "launch",
    program = program,
    args = args or {},
    cwd = cwd,
    stopOnEntry = false,
    sourceLanguages = { "rust" },
    expressions = "simple",
  }
end

function M.setup()
  local dap = require "dap"

  dap.adapters.codelldb = {
    type = "server",
    port = "${port}",
    executable = {
      command = vim.fn.stdpath "data" .. "/mason/bin/codelldb",
      args = { "--port", "${port}" },
    },
  }

  dap.configurations.rust = {
    {
      name = "Debug binary (cargo build)",
      type = "codelldb",
      request = "launch",
      cwd = "${workspaceFolder}",
      stopOnEntry = false,
      sourceLanguages = { "rust" },
      program = function()
        return coroutine.create(function(co)
          cargo_build({ "build" }, vim.fn.getcwd(), nil, function(exes)
            pick(exes, "Select binary", function(exe)
              coroutine.resume(co, exe)
            end)
          end)
        end)
      end,
    },
    {
      name = "Debug binary (pick file)",
      type = "codelldb",
      request = "launch",
      cwd = "${workspaceFolder}",
      stopOnEntry = false,
      sourceLanguages = { "rust" },
      program = function()
        return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/target/debug/", "file")
      end,
    },
  }
end

-- Returns the innermost `cargo test` runnable rust-analyzer offers at the cursor.
local function nearest_test_runnable(bufnr, on_found)
  local client = vim.lsp.get_clients({ bufnr = bufnr, name = "rust_analyzer" })[1]
  if not client then
    vim.notify("rust-analyzer is not attached to this buffer", vim.log.levels.ERROR)
    return
  end

  local params = vim.lsp.util.make_position_params(0, client.offset_encoding)
  client:request("experimental/runnables", params, function(err, runnables)
    if err or not runnables then
      vim.notify("rust-analyzer runnables failed: " .. vim.inspect(err), vim.log.levels.ERROR)
      return
    end

    local best, best_size
    for _, r in ipairs(runnables) do
      local args = r.args or {}
      if r.kind == "cargo" and args.cargoArgs and args.cargoArgs[1] == "test" and r.location then
        local range = r.location.targetRange
        local size = range["end"].line - range.start.line
        if not best or size < best_size then
          best, best_size = r, size
        end
      end
    end

    if best then
      on_found(best)
    else
      vim.notify("No test found under cursor", vim.log.levels.WARN)
    end
  end, bufnr)
end

function M.debug_test()
  nearest_test_runnable(vim.api.nvim_get_current_buf(), function(runnable)
    local args = runnable.args
    local cwd = args.workspaceRoot or args.cwd
    local build_args = vim.list_extend({ "test", "--no-run" }, vim.list_slice(args.cargoArgs, 2))

    cargo_build(build_args, cwd, args.environment, function(exes)
      pick(exes, "Select test binary", function(exe)
        last_test = launch_config(runnable.label, exe, args.executableArgs, cwd)
        require("dap").run(last_test)
      end)
    end)
  end)
end

function M.debug_last_test()
  if not last_test then
    vim.notify("No Rust test has been debugged yet", vim.log.levels.WARN)
    return
  end
  require("dap").run(last_test)
end

return M
