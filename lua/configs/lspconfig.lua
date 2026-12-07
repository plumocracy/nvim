require("nvchad.configs.lspconfig").defaults()

vim.diagnostic.config {
  severity_sort = true,
  virtual_text = {
    severity = { min = vim.diagnostic.severity.ERROR },
  },
}

local servers = { "html", "cssls", "rust_analyzer", "gopls", "roc_ls" }
vim.lsp.enable(servers)

local map = vim.keymap.set

