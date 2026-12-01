local M = {}

function M.get_os()
  local sysname = vim.uv.os_uname().sysname
  if sysname == "Windows_NT" then
    return "windows"
  elseif sysname == "Darwin" then
    return "macos"
  end
  return "linux"
end

function M.has_executable(name)
  return vim.fn.executable(name) == 1
end

function M.has_cc()
  return M.has_executable("cc") or M.has_executable("gcc") or M.has_executable("clang")
end

function M.has_pandoc()
  return M.has_executable("pandoc")
end

function M.has_neovide()
    return vim.g.neovide
end

function M.has_neovim_0_12()
  return vim.fn.has("nvim-0.12") == 1
end

function M.has_node()
    return vim.fn.executable("node") == 1 or vim.fn.executable("npm") == 1
end

function M.has_typst()
  if vim.fn.executable("typst") == 1 then
    return true
  end
  local mason_path = vim.fn.stdpath("data") .. "/mason/packages/typst"
  if vim.uv.fs_stat(mason_path) ~= nil then
    return pcall(vim.fn, "typst") or true
  end
  return false
end

function M.has_python_debugger()
  local debugpy_path = vim.fn.stdpath("data") .. "/mason/packages/debugpy/venv/bin/python"
  if vim.uv.fs_stat(debugpy_path) ~= nil then
    return true
  end
  local venv = os.getenv("VIRTUAL_ENV")
  if venv and vim.uv.fs_stat(venv .. "/bin/python") then
    return true
  end
  return false
end

function M.has_java_debugger()
  local jdtls_path = vim.fn.stdpath("data") .. "/mason/packages/jdtls"
  return vim.uv.fs_stat(jdtls_path) ~= nil and M.has_executable("java")
end

function M.has_go_debugger()
  if not M.has_executable("go") then
    return false
  end
  local ok, _ = pcall(require, "nvim-dap-go")
  return ok
end

function M.has_ollama()
  local ollama_host = os.getenv("OLLAMA_HOST") or "127.0.0.1:11434"
  if not ollama_host:find(":") then
    ollama_host = ollama_host .. ":11434"
  end
  local is_windows = vim.loop.os_uname().sysname == "Windows_NT"
  local cmd
  if is_windows then
    cmd = { "cmd", "/c", "curl", "-s", "-o", "NUL", "-w", "%{http_code}", "--connect-timeout", "2", "http://" .. ollama_host .. "/api/tags" }
  else
    cmd = { "sh", "-c", "curl -s -o /dev/null -w '%{http_code}' --connect-timeout 2 http://" .. ollama_host .. "/api/tags 2>/dev/null || echo '000'" }
  end
  local result = vim.fn.system(cmd)
  return result and vim.trim(result) ~= "000" and vim.trim(result) ~= ""
end

function M.has_yarn()
  return vim.fn.executable("yarn") == 1
end

M.five_star_feed_url = "https://sez11a.github.io/VimStar/feed.xml"

function M.get_latest_update()
  local is_windows = vim.loop.os_uname().sysname == "Windows_NT"
  local cmd
  if is_windows then
    cmd = { "cmd", "/c", "curl", "-s", "--connect-timeout", "4", M.five_star_feed_url }
  else
    cmd = { "sh", "-c", "curl -s --connect-timeout 4 -o - " .. M.five_star_feed_url .. " 2>/dev/null" }
  end
  local feed = vim.fn.system(cmd)
  if vim.trim(feed) == "" then
    return nil
  end

  local entry = feed:match("entry>(.-)</entry>")
  if not entry then
    return nil
  end

  -- On the entry, strip surrounding tags we don't need and grab the values.
  local title = entry:match("<title type=\"html\">(.-)</title>")
  if not title then
    title = entry:match("<title>(.-)</title>")
  end
  local updated = entry:match("<updated>(.-)</updated>")

  local link
  for candidate in entry:gmatch('href="([^"]+%.[^/"]+)"') do
    link = candidate
    break
  end
  if not link then
    return nil
  end

  -- Fix duplicate "VimStar" in URL path (feed has bug with double VimStar)
  link = link:gsub("/VimStar/VimStar/", "/VimStar/")

  return {
    title = title,
    updated = updated,
    link = link,
  }
end

function M.report(msg)
  vim.notify(msg, vim.log.levels.WARN, { title = "VimStar" })
end

local REQUIREMENT_CHECKS = {
  git = function()
    return M.has_executable("git"), "install git (needed to clone parsers)"
  end,
  cc = function()
    return M.has_cc(), "install a C compiler (cc, gcc, or clang) to build grammars from source"
  end,
  node = function()
    return M.has_node(), "install node/npm to build TypeScript grammars"
  end,
}

local PARSER_REQUIREMENTS = {
  markdown = { "git", "cc" },
  markdown_inline = { "git", "cc" },

  c = { "git", "cc" },

  typescript = { "git", "node" },
}

function M.check_parser_requirements(lang)
  local reqs = PARSER_REQUIREMENTS[lang] or { "git" }
  local missing = {}
  for _, tok in ipairs(reqs) do
    local ok, msg = REQUIREMENT_CHECKS[tok]()
    if not ok then
      missing[#missing + 1] = msg
    end
  end
  return missing
end

return M