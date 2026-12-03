local M = {}

local servers = {
  "lua_ls",           -- Lua
  "ts_ls",            -- TypeScript/JavaScript/JSX
  "gopls",            -- Go
  "pyright",          -- Python
  "rust_analyzer",    -- Rust
  "html",             -- HTML
  "cssls",            -- CSS
  "jsonls",           -- JSON
  "ruby_lsp",         -- Ruby
  "jdtls",            -- Java
  "kotlin_language_server", -- Kotlin
  "lemminx",          -- XML
  "clangd",           -- C/C++
  "sqlls",            -- SQL
  "bashls",           -- Shell script
  "autotools_ls",     -- Makefile
}

local function setup_mason()
  require("mason").setup({
    ui = {
      icons = {
        package_installed = "✓",
        package_pending = "➜",
        package_uninstalled = "✗"
      }
    }
  })
end

function M.setup()
  setup_mason()
  require("mason-lspconfig").setup({
    ensure_installed = servers,
    -- 各サーバーは lsp_config.lua で設定してから有効にする。
    automatic_enable = false,
  })
end

function M.install()
  setup_mason()
  local registry = require("mason-registry")
  local refreshed
  registry.refresh(function(success)
    refreshed = success
  end)
  if not vim.wait(120000, function() return refreshed ~= nil end) then
    error("Timed out refreshing the Mason registry")
  end
  if not refreshed then
    error("Could not refresh the Mason registry. See :MasonLog.")
  end

  -- mason-lspconfig の ensure_installed はヘッドレス起動では実行されない。
  local packages = require("mason-lspconfig.mappings").get_mason_map().lspconfig_to_package
  local pending, failures = {}, {}
  for _, server in ipairs(servers) do
    local package_name = packages[server]
    if not package_name or not registry.has_package(package_name) then
      table.insert(failures, server .. " (not in the Mason registry)")
    else
      local package = registry.get_package(package_name)
      if not package:is_installed() then
        pending[server] = true
        print("Installing " .. server .. " (" .. package_name .. ")")
        local started, reason = pcall(package.install, package, {}, function(success)
          pending[server] = nil
          if success then
            vim.schedule(function() print("Installed " .. server) end)
          else
            table.insert(failures, server)
          end
        end)
        if not started then
          pending[server] = nil
          table.insert(failures, server .. " (" .. tostring(reason) .. ")")
        end
      end
    end
  end

  if not vim.wait(900000, function() return next(pending) == nil end) then
    for server in pairs(pending) do
      table.insert(failures, server .. " (timed out)")
    end
  end
  if #failures > 0 then
    table.sort(failures)
    error("Mason setup failed for " .. table.concat(failures, ", ") .. ". See :MasonLog.")
  end
end

return M
