local M = {}

function WikiMonthLink()
  return print(os.date("[%B %Y](/journal/%Y/%m/plan.md)"))
end

local DEFAULT_PDF_VIEWERS = {
  linux = { "xdg-open" },
  macos = { "open" },
  windows = { "cmd", "/c", "start", "" },
}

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

  local command = vim.list_extend(vim.deepcopy(viewer), { vim.fn.fnamemodify(path, ":p") })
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

return M
