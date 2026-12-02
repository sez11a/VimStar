local M = {}

function WikiMonthLink()
  return print(os.date("[%B %Y](/journal/%Y/%m/plan.md)"))
end

local DEFAULT_PDF_VIEWERS = {
  linux = { "xdg-open" },
  macos = { "open" },
  windows = { "cmd", "/c", "start", "" },
}

-- Escape regex metacharacters so a file path is matched literally by pgrep,
-- which takes an extended regex pattern.
local function escape_regex(s)
  return s:gsub("(%W)", "\\%1")
end

-- Returns true when a process with this PDF path in its command line is
-- currently running — e.g. a viewer opened for this file. Best-effort:
-- only Linux and macOS get this check; on Windows we can't detect it, so
-- we fall back to always opening a viewer.
local function pdf_viewer_is_running(abs_path)
  local os_name = require("vimstar.depcheck").get_os()
  if os_name == "windows" then
    return false
  end
  local command = "pgrep -f " .. vim.fn.shellescape(escape_regex(abs_path))
  local ok, output = pcall(vim.fn.system, command)
  if not ok or type(output) ~= "string" then
    return false
  end
  return output:match("%S") ~= nil
end

function M.open_pdf(path)
  local depcheck = require("vimstar.depcheck")
  local os_name = depcheck.get_os()
  local configured_viewers = vim.g.vimstar_pdf_viewers or {}
  local viewer = configured_viewers[os_name] or DEFAULT_PDF_VIEWERS[os_name]

  if type(viewer) == "string" then
    viewer = { viewer }
  end
  if type(viewer) ~= "table" or #viewer == 0 then
    vim.notify("No PDF viewer configured for " .. os_name, vim.log.levels.WARN, { title = "VimStar" })
    return
  end

  local abs_path = vim.fn.fnamemodify(path, ":p")

  if pdf_viewer_is_running(abs_path) then
    vim.notify("PDF is already open; the viewer will refresh it automatically.", vim.log.levels.INFO, { title = "VimStar" })
    return
  end

  local command = vim.list_extend(vim.deepcopy(viewer), { abs_path })
  local job_id = vim.fn.jobstart(command, { detach = true })
  if job_id <= 0 then
    vim.notify("Could not open PDF viewer: " .. table.concat(viewer, " "), vim.log.levels.WARN, { title = "VimStar" })
  end
end

-- Pandoc <format> to compile documents quickly and easily:
vim.api.nvim_create_user_command("Pandoc", function(args)
  local extension = args.args:match("^(%S+)")
  local output_path = vim.fn.expand("%:r") .. "." .. extension
  vim.cmd(
    "!pandoc -i "
      .. vim.fn.fnameescape(vim.fn.expand("%"))
      .. " -o "
      .. vim.fn.fnameescape(vim.fn.expand("%:r"))
      .. "."
      .. args.args
  )

  if extension == "pdf" and vim.v.shell_error == 0 then
    M.open_pdf(output_path)
  end
end, {
  nargs = 1,
})

function M.ThreeWayDiff()
  local current_file = vim.fn.expand('%')
  if current_file == '' then
    vim.notify('No file in current buffer', vim.log.levels.WARN)
    return
  end

  -- Prompt for branches
  local base = vim.fn.input('Base branch (master/main): ', 'master')
  if base == '' then return end

  local other = vim.fn.input('Other branch: ')
  if other == '' then return end

  -- Layout: left = base, middle = current, right = other
  vim.cmd('only')

  -- Left: base branch
  vim.cmd('leftabove vsplit')
  vim.cmd('Gedit ' .. base .. ':%')
  vim.cmd('diffthis')

  -- Middle: current version
  vim.cmd('wincmd l')
  vim.cmd('diffthis')

  -- Right: other branch
  vim.cmd('rightbelow vsplit')
  vim.cmd('Gedit ' .. other .. ':%')
  vim.cmd('diffthis')

  -- Return focus to the middle window
  vim.cmd('wincmd h')
end

function MoveMotion(motion)
  vim.cmd.normal(motion)
end

-- WordStar Diamond in Insert Mode
vim.keymap.set("i", "<C-s>", function() MoveMotion("h") end, { noremap = true, silent = true })
vim.keymap.set("i", "<C-d>", function() MoveMotion("l") end, { noremap = true, silent = true })
vim.keymap.set("i", "<C-e>", function() MoveMotion("k") end, { noremap = true, silent = true })
vim.keymap.set("i", "<C-x>", function() MoveMotion("j") end, { noremap = true, silent = true })

-- WordStar Extended in Insert Mode
vim.keymap.set("i", "<C-f>", function() MoveMotion("w") end, { noremap = true, silent = true })
vim.keymap.set("i", "<C-a>", function() MoveMotion("b") end, { noremap = true, silent = true })
vim.keymap.set("i", "<C-r>", function() MoveMotion("<C-b>") end, { noremap = true, silent = true })
vim.keymap.set("i", "<C-c>", function() MoveMotion("<C-f>") end, { noremap = true, silent = true })
vim.keymap.set("i", "<C-w>", function() MoveMotion("<C-y>") end, { noremap = true, silent = true })
vim.keymap.set("i", "<C-z>", function() MoveMotion("<C-e>") end, { noremap = true, silent = true })

-- Thesaurus completion: look up the current word in the thesaurus file and
-- show matching synonyms in a selection list.
-- Bypasses nvim-cmp so the result is always thesaurus synonyms, not cmp's
-- buffer/LSP results. Selecting a synonym replaces the whole word; cancelling
-- (Esc / q) leaves the original word untouched.
function M.thesaurus_complete()
  local word = vim.fn.expand("<cword>")
  if word == "" then
    vim.notify("No word under cursor", vim.log.levels.WARN, { title = "VimStar" })
    return
  end

  local thesaurus_file = vim.o.thesaurus
  if thesaurus_file == "" then
    vim.notify("No thesaurus file configured ('thesaurus' option is empty)", vim.log.levels.WARN, { title = "VimStar" })
    return
  end

  local ok, lines = pcall(vim.fn.readfile, thesaurus_file)
  if not ok or #lines == 0 then
    vim.notify("Could not read thesaurus file: " .. thesaurus_file, vim.log.levels.WARN, { title = "VimStar" })
    return
  end

  local synonyms = {}
  local found = false
  for _, line in ipairs(lines) do
    local parts = vim.split(line, ",", { plain = true, trimempty = true })
    if #parts > 0 and parts[1]:lower() == word:lower() then
      for i = 2, #parts do
        table.insert(synonyms, parts[i])
      end
      found = true
      break
    end
  end

  if not found or #synonyms == 0 then
    vim.notify("No thesaurus matches for '" .. word .. "'", vim.log.levels.INFO, { title = "VimStar" })
    return
  end

  -- Dismiss nvim-cmp if its menu is open
  local cmp_ok, cmp = pcall(require, "cmp")
  if cmp_ok and cmp.visible() then
    cmp.abort()
  end

  -- Find word boundaries (1-indexed columns) so the whole word is replaced,
  -- no matter where the cursor sits within it.
  local cursor = vim.api.nvim_win_get_cursor(0)
  local line_num = cursor[1]
  local col_1indexed = cursor[2] + 1
  local line = vim.fn.getline(".")

  local start_col = col_1indexed
  while start_col > 1 do
    local ch = line:sub(start_col - 1, start_col - 1)
    if ch:match("[%w_]") then
      start_col = start_col - 1
    else
      break
    end
  end

  local end_col = col_1indexed
  while end_col < #line do
    local ch = line:sub(end_col + 1, end_col + 1)
    if ch:match("[%w_]") then
      end_col = end_col + 1
    else
      break
    end
  end

  -- Convert to 0-indexed, exclusive-end for nvim_buf_set_text
  local start_0indexed = start_col - 1
  local end_0indexed = end_col

  vim.ui.select(synonyms, {
    prompt = "Thesaurus synonyms for '" .. word .. "':",
  }, function(choice)
    if choice == nil then
      -- User cancelled (Esc / q) — leave the original word untouched
      return
    end
    -- Replace the whole word with the chosen synonym
    vim.api.nvim_buf_set_text(0, line_num - 1, start_0indexed, line_num - 1, end_0indexed, { choice })
    -- Place cursor after the inserted word
    vim.api.nvim_win_set_cursor(0, { line_num, start_0indexed + #choice })
  end)
end

return M
