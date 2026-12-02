require("nvchad.configs.lspconfig").defaults()

local servers = { "html", "cssls" ,"pyright", "asm_lsp", "qmlls", "jdtls", "clangd", "texlab", "marksman", "gopls", "kotlin_language_server"}
vim.lsp.enable(servers)
vim.lsp.config.clangd = {
  cmd = {
    "clangd",
    "--fallback-style=webkit",
    "--background-index",
    "--clang-tidy",
    "--experimental-modules-support",
  }
}
