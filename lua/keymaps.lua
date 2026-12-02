local map = vim.keymap.set
local expr_options = { expr = true, silent = true }
--Remap for dealing with visual line wraps
map("n", "k", "v:count == 0 ? 'gk' : 'k'", expr_options)
map("n", "j", "v:count == 0 ? 'gj' : 'j'", expr_options)

local blocks = require("vimstar.blocks")
local builtin = require("telescope.builtin")
local wk = require("which-key")
local depcheck = require("vimstar.depcheck")
local internal = require("vimstar.internal")
local templates = require("vimstar.templates")

local function save_as_dialog()
    require("saveas").open()
end

local function abandon_changes_and_quit()
    local dirty_buffers = {}
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified then
            table.insert(dirty_buffers, buf)
        end
    end

    if #dirty_buffers == 0 then
        vim.cmd("q")
        return
    end

    local messages = { "You have unsaved changes:" }
    for _, buf in ipairs(dirty_buffers) do
        local filename = vim.api.nvim_buf_get_name(buf)
        local display = filename ~= "" and vim.fn.fnamemodify(filename, ":t") or "this buffer"
        table.insert(messages, "  - " .. display)
    end
    local choice = vim.fn.confirm(
        table.concat(messages, "\n") .. "\n\nSave before quitting?",
        "&Save and Quit\n&Abandon Changes and Quit\n&Cancel",
        1
    )
    if choice == 1 then
        for _, buf in ipairs(dirty_buffers) do
            vim.api.nvim_buf_call(buf, function()
                vim.cmd("write")
            end)
        end
        vim.cmd("qa")
    elseif choice == 2 then
        vim.cmd("qa!")
    end
end

local function run_git_pull()
  local vimstar_dir = vim.fn.stdpath("config")
  local is_windows = vim.loop.os_uname().sysname == "Windows_NT"
  local cmd
  if is_windows then
    cmd = string.format('cd %s && git pull origin master', vim.fn.shellescape(vimstar_dir))
  else
    cmd = string.format("cd %s && git pull origin master", vim.fn.shellescape(vimstar_dir))
  end
  vim.cmd("!" .. cmd)
end

local function open_url(url)
  local os_name = vim.loop.os_uname().sysname
  local cmd
  if os_name == "Linux" then
    cmd = { "xdg-open", url }
  elseif os_name == "Darwin" then
    cmd = { "open", url }
  else
    cmd = { "cmd", "/c", "start", "", url }
  end
  vim.fn.jobstart(cmd, { detach = true, on_exit = function() end })
end

local function last_update_state_path()
  return vim.fn.stdpath("state") .. "/vimstar/latest_update_date"
end

local function read_last_update()
  local path = last_update_state_path()
  local lines
  local ok, err = pcall(function()
    lines = vim.fn.readfile(path)
  end)
  if not ok then
    return nil
  end
  return lines[1]
end

local function write_last_update(updated)
  local path = last_update_state_path()
  vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
  vim.fn.writefile({ tostring(updated) }, path)
end

local function update_vimstar()
  local latest = depcheck.get_latest_update()
  if not latest then
    vim.notify("You may be offline. Connect to the network to check for a VimStar update.", vim.log.levels.WARN, { title = "VimStar" })
    return
  end

  local last_updated = read_last_update()
  local already_current = last_updated ~= nil and latest.updated == last_updated

  if already_current then
    vim.notify("VimStar is already up to date; this is a routine pull.", vim.log.levels.INFO, { title = "VimStar" })
    run_git_pull()
    return
  end

  -- Reveal the announcement in the browser and offer to install it.
  open_url(latest.link)

  local confirm = vim.ui.confirm
  if not confirm then
    -- Fallback for older Neovim versions without vim.ui.confirm
    local choice = vim.fn.confirm(
      ("A new update is available on the VimStar website:\n\n%s\n\n%s\n\nUpdate VimStar now?"):format(latest.title, latest.updated),
      "&Yes\n&No",
      1
    )
    if choice == 1 then
      run_git_pull()
      write_last_update(latest.updated)
    end
    return
  end

  confirm({
    title = "VimStar Update",
    message = ("A new update is available on the VimStar website:\n\n**%s**\n\n%s\n\nUpdate VimStar now."):format(latest.title, latest.updated)
  }, function(confirmed)
    if confirmed then
      run_git_pull()
      write_last_update(latest.updated)
    end
  end)
end

wk.add(
  {
    -- Block and Save Menu
    { "<leader>k", group = "Block and Save" },
    { "<leader>k-", "", desc = "────────── SAVE ──────────" },
    { "<leader>ke", "<cmd> enew <CR>", desc = "New Buffer" },
    { "<leader>ko", "<cmd> Explore <CR>", desc = "Open File" },
    { "<leader>kl", "<cmd> cd %:p:h |<CR>|", desc = "Change Working Dir" },
    { "<leader>ks", function()
        if vim.fn.bufname() == "" then
          save_as_dialog()
        else
          vim.cmd.w()
        end
      end, desc = "Save" },
    { "<leader>kt", function()
        save_as_dialog()
        end,
      desc = "Save As"
    },
    { "<leader>kx", function()
        if vim.fn.bufname() == "" then
          vim.ui.input({ prompt = "Save and exit as: ", default = vim.fn.getcwd() .. "/" }, function(input)
            if input then
              vim.cmd("silent write " .. input)
              vim.cmd.quit()
            end
          end)
        else
          vim.cmd.wq()
        end
      end, desc = "Save and Exit" },
    { "<leader>km", function()
    if not depcheck.has_executable("markmap") and vim.fn.executable("yarn") == 0 then
      vim.notify("Please install markmap-cli (yarn global add markmap-cli) to enable this feature", vim.log.levels.WARN, { title = "VimStar" })
      return
    end
    vim.cmd("MarkmapSave")
  end, desc = "Save Markmap" },
    { "<leader>kq", function()
        abandon_changes_and_quit()
      end, desc = "Quit" },
    { "<leader>kf", "<cmd> terminal <CR>", desc = "Open Terminal" },
    { "<leader>k_", "", desc = "────────── BLOCK ──────────" },
    { "<leader>kb", blocks.mark_begin, desc = "Begin Block" },
    { "<leader>kk", blocks.mark_end, desc = "End Block" },
    { "<leader>kc", blocks.copy_block, desc = "Copy Block" },
    { "<leader>kw", blocks.copy_block_to_clipboard, desc = "Copy Block to Clipboard" },
    { "<leader>kv", blocks.move_block, desc = "Move Block" },
    { "<leader>ky", blocks.delete_block, desc = "Delete Block" },
    { "<leader>kh", blocks.toggle_visibility, desc = "Hide/Show Block" },
    { "<leader>ku", require("vimstar.blocks").toggle_previous_block, desc = "Toggle Previous Block" },
    { "<leader>k<", require("vimstar.blocks").unmark_block, desc = "Unmark Block" },
    { "<leader>kn", blocks.toggle_column_mode, desc = "Toggle Column Mode" },
    { "<leader>k~", "", desc = "────────── BUFFER ──────────" },
    { "<leader>kj", "<cmd> bd <CR>", desc = "Close Buffer" },
    { "<leader>kr", "<cmd> Neotree buffers reveal float <CR>", desc = "Switch Buffer" },

    -- Onscreen Format menu
    { "<leader>o", group = "Onscreen Format" },
    { "<leader>oa", vim.lsp.buf.code_action, desc = "Code Actions" },
    { "<leader>ob", "<cmd>RenderMarkdown toggle<cr>", desc = "Toggle Markdown Rendering" },
    { "<leader>oc", function ()
          vim.b.x = not vim.b.x
          require('cmp').setup.buffer { enabled = not vim.b.x }
          end,
          desc = "Toggle Autocompletion"
    },
    { "<leader>od", vim.lsp.buf.definition, desc = "Show Definition" },
    { "<leader>of", vim.lsp.buf.format, desc = "Format Buffer" },
    { "<leader>oj", "<cmd> %!jq .<CR>", desc = "Use jq to format JSON" },
    { "<leader>ok", "<cmd> bnext <CR>", desc = "Next Buffer" },
    { "<leader>ol", "<cmd> ToggleDiag <CR>", desc = "Toggle Diagnostics" },
    { "<leader>om", function()
    if not depcheck.has_executable("markmap") and vim.fn.executable("yarn") == 0 then
      vim.notify("Please install markmap-cli (yarn global add markmap-cli) to enable this feature", vim.log.levels.WARN, { title = "VimStar" })
      return
    end
    vim.cmd("MarkmapOpen")
  end, desc = "Open Markmap" },
    { "<leader>on", "<cmd> ZenmodeToggle <CR>", desc = "Toggle Distraction-free Mode" },
    { "<leader>oo", "<cmd> set nospell <CR>", desc = "Spell Check Off" },
    { "<leader>oi", "<Plug>CycleListType", desc = "Cycle List Type" },
    { "<leader>op", function()
      if not depcheck.has_executable("node") and vim.fn.executable("npm") == 0 then
        vim.notify("Please install node/npm for LivePreview (visit github.com/brianhuster/live-preview.nvim)", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("LivePreview start") 
    end, desc = "Markdown Live Preview" },
    { "<leader>oq", "<cmd> LivePreview close <CR>", desc = "Stop Live Preview" },
    { "<leader>or", vim.lsp.buf.references, desc = "Show References" },
    { "<leader>os", "<cmd> set spell <CR>", desc = "Spell Check" },
    { "<leader>ot", function()
      if not depcheck.has_typst() then
        vim.notify("Please install Typst for preview (run :Mason or install typst)", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("TypstPreview toggle")
    end, desc = "Typst Preview Toggle" },
    { "<leader>ow", function()
      if not depcheck.has_executable("markmap") and not depcheck.has_yarn() then
        vim.notify("Please install markmap-cli or yarn for this feature", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("MarkmapWatch")
    end, desc = "Markmap Watch" },

    -- Print Controls Menu 
    { "<leader>p", group = "Print Controls" },
    { "<leader>pb", function()
      if not depcheck.has_pandoc() then
        vim.notify("Please install Pandoc and Typst for this feature", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("Pandoc pdf --to pdf --pdf-engine typst " .. templates.pandoc_template("typst/book.typ"))
    end, desc="Convert Markdown to PDF: book template" },
    { "<leader>pp", function()
      if not depcheck.has_pandoc() then
        vim.notify("Please install Pandoc and Typst for this feature", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("Pandoc pdf --to pdf --pdf-engine typst " .. templates.pandoc_template("typst/article-handout.typ"))
    end, desc="Convert Markdown to PDF: article/handout template" },
    { "<leader>pe", function()
      if not depcheck.has_pandoc() then
        vim.notify("Please install Pandoc and Typst for this feature", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("Pandoc pdf --to pdf --pdf-engine typst " .. templates.pandoc_template("typst/planner-page.typ"))
    end, desc="Convert Markdown to PDF: planner page template (n-up)" },
    { "<leader>pl", function()
      if not depcheck.has_pandoc() then
        vim.notify("Please install Pandoc and Typst for this feature", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("Pandoc pdf --to pdf --pdf-engine typst " .. templates.pandoc_template("typst/business-letter.typ"))
    end, desc = "Convert Markdown to PDF: business letter template" },
    { "<leader>pk", function()
      if not depcheck.has_pandoc() then
        vim.notify("Please install Pandoc and Typst for this feature", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("Pandoc pdf --to pdf --pdf-engine typst " .. templates.pandoc_template("typst/book-bookly.typ"))
    end, desc="Convert Markdown to PDF: bookly book template" },
    { "<leader>pv", function()
      if not depcheck.has_pandoc() then
        vim.notify("Please install Pandoc and Typst for this feature", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("Pandoc pdf --to pdf --pdf-engine typst " .. templates.pandoc_template("typst/book-beta-readers.typ"))
    end, desc="Convert Markdown to PDF: beta readers book template" },
    { "<leader>pr", function()
      if not depcheck.has_pandoc() then
        vim.notify("Please install Pandoc and Typst for this feature", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("Pandoc pdf --to pdf --pdf-engine typst " .. templates.pandoc_template("typst/report.typ"))
    end, desc="Convert Markdown to PDF: report template" },
    { "<leader>pm", function()
      if not depcheck.has_executable("markmap") and not depcheck.has_yarn() then
        vim.notify("Please install markmap-cli or yarn for this feature", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("MarkmapOpen")
    end, desc = "View Mindmap in Browser" },
    { "<leader>pn", function()
      if not depcheck.has_executable("markmap") and not depcheck.has_yarn() then
        vim.notify("Please install markmap-cli or yarn for this feature", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("MarkmapSave")
    end, desc = "Save Mindmap; don't open it" },
    { "<leader>pS", function()
      if not depcheck.has_pandoc() then
        vim.notify("Please install Pandoc to enable ODT export.", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require("vimstar.shunn_odt").export({
        reference_doc = templates.resolve("odt/shunn-modern-reference.odt"),
        filter = templates.resolve("odt/shunn-frontmatter.lua"),
      })
    end, desc = "Convert Markdown to ODT: Submission Format" },
    { "<leader>ph", function()
      if not depcheck.has_pandoc() then
        vim.notify("Please install Pandoc to enable HTML export (visit pandoc.org)", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("Pandoc html --to html")
    end, desc = "Convert Markdown to HTML"},
    { "<leader>po", function()
      if not depcheck.has_pandoc() then
        vim.notify("Please install Pandoc to enable ODT export (visit pandoc.org)", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("Pandoc odt")
    end, desc = "Convert Markdown to ODT"},
    { "<leader>ps", function()
      if not depcheck.has_pandoc() then
        vim.notify("Please install Pandoc and Typst for this feature", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      vim.cmd("Pandoc pdf --to pdf --pdf-engine typst " .. templates.pandoc_template("typst/submission-format.typ"))
    end, desc = "Convert Markdown to PDF: Submission Format"},
    -- Quick Menu
    { "<leader>q", group = "Quick Menu" },
    { "<leader>q_", "", desc = "────────── CURSOR ─────────" },
    { "<leader>qb", blocks.jump_to_begin, desc = "Jump to Block Begin" },
    { "<leader>qk", blocks.jump_to_end, desc = "Jump to Block End" },
    { "<leader>qv", blocks.jump_to_source, desc = "Jump to Move Source" },
    { "<leader>qe", function() MoveMotion("gg") end, { noremap = true, silent = true }, desc = "Jump to Top" },
    { "<leader>qs", function() MoveMotion("0") end, { noremap = true, silent = true }, desc = "Jump to Left" },
    { "<leader>qd", function() MoveMotion("$") end, { noremap = true, silent = true }, desc = "Jump to Right" },
    { "<leader>qx", function() MoveMotion("G") end, { noremap = true, silent = true }, desc = "Jump to Bottom" },
    { "<leader>qp", function() MoveMotion("<C-o>") end, { noremap = true, silent = true }, desc = "Jump to Previous Position"},
    { "<leader>q-", "", desc = "────────── FIND ──────────" },
    { "<leader>qf", builtin.live_grep, desc = "Find in Files"},
    { "<leader>q~", "", desc = "────────── MANAGE ─────────" },
    { "<leader>qu", update_vimstar, desc = "Update VimStar" },
    { "<leader>ql", "<cmd> Lazy <CR>", desc = "Manage plugins with Lazy" },
    { "<leader>qm", "<cmd> Mason <CR>", desc = "Manage LSP and linters with Mason" },
    { "<leader>qt", function()
        require("vimstar.treesitter").update()
      end, desc = "Update Treesitter highlighting" },

    -- Debug menu
    { "<leader>d", group = "Debug" },
    { "<leader>db", function()
      if not pcall(require, "dap") then
        vim.notify("Please install debugpy (Python) or jdtls (Java) for debugging support", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require("dap").toggle_breakpoint()
    end, desc = "Toggle Breakpoint" },
    { "<leader>dB", function()
      if not pcall(require, "dap") then
        vim.notify("Please install debugpy (Python) or jdtls (Java) for debugging support", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require("dap").set_breakpoint(vim.fn.input('Breakpoint condition: ')) 
    end, desc = "Conditional Breakpoint" },
    { "<leader>dc", function()
      if not pcall(require, "dap") then
        vim.notify("Please install debugpy (Python) or jdtls (Java) for debugging support", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require("dap").continue()
    end, desc = "Continue" },
    { "<leader>dx", function()
      if not pcall(require, "dap") then
        vim.notify("Please install debugpy (Python) or jdtls (Java) for debugging support", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require("dap").terminate()
    end, desc = "Terminate" },
    { "<leader>do", function()
      if not pcall(require, "dap") then
        vim.notify("Please install debugpy (Python) or jdtls (Java) for debugging support", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require("dap").step_over()
    end, desc = "Step Over" },
    { "<leader>di", function()
      if not pcall(require, "dap") then
        vim.notify("Please install debugpy (Python) or jdtls (Java) for debugging support", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require("dap").step_into()
    end, desc = "Step Into" },
    { "<leader>dt", function()
      if not pcall(require, "dap") then
        vim.notify("Please install debugpy (Python) or jdtls (Java) for debugging support", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require("dap").step_out()
    end, desc = "Step Out" },
    -- Code Menu
    { "<leader>c", group = "Code" },
    { "<leader>ca", function()
      if not pcall(require, "codecompanion") then
        vim.notify("Please install Ollama to enable AI features (visit ollama.com)", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require("CodeCompanionActions").run()
    end, mode = "v", desc = "AI Actions on Selection" },
    { "<leader>cc", function()
      if not pcall(require, "codecompanion") then
        vim.notify("Please install Ollama to enable AI features (visit ollama.com)", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require("codecompanion").chat()
    end, desc = "AI Chat" },
    { "<leader>ci", function()
      if not pcall(require, "codecompanion") then
        vim.notify("Please install Ollama to enable AI features (visit ollama.com)", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require("CodeCompanionInline").run()
    end, mode = {"n", "v"}, desc = "Inline AI Edit" },
    { "<leader>cw", function()
          require("neocodeium").toggle()
          -- Optional: notify for feedback
          if require("neocodeium").visible() or vim.fn.exists(":NeoCodeium") == 2 then
            vim.notify("NeoCodeium: " .. (require("neocodeium").get_status() and "Enabled" or "Disabled"),
              vim.log.levels.INFO)
          end
      end, desc = "Toggle Neocodeium (Windsurf)" },
    -- Java Menu
    { "<leader>j", group = "Java" },
    { "<leader>jd", function()
      if not pcall(require, "jdtls") then
        vim.notify("Please install jdtls for Java support (run :Mason)", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require('jdtls').test_class()
    end, desc = "Java Test Class" },
    { "<leader>jn", function()
      if not pcall(require, "jdtls") then
        vim.notify("Please install jdtls for Java support (run :Mason)", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require('jdtls').test_nearest_method()
    end, desc = "Java Test Nearest" },
    { "<leader>ji", function()
      if not pcall(require, "jdtls") then
        vim.notify("Please install jdtls for Java support (run :Mason)", vim.log.levels.WARN, { title = "VimStar" })
        return
      end
      require('jdtls').organize_imports()
    end, desc = "Java Organize Imports" },

    -- Wiki Menu
    { "<leader>w", group = "Wiki" },
    { "<leader>wi", "<cmd>lua vim.cmd('WikiJournalIndex')<CR>", desc = "Wiki Journal Index" },

    -- Find Menu
    { "<leader>f", group = "Find Menu" },
    { "<leader>fs", "<cmd> Telescope find_files <CR>", desc = "Telescope Find Files" },
    { "<leader>fp", "<cmd> Telescope git_files <CR>", desc = "Telescope Git Files" },
    { "<leader>fz", "<cmd> Telescope live_grep <CR>", desc = "Telescope Live Grep" },
    { "<leader>fg", builtin.live_grep, desc = "Live Grep" },
    { "<leader>fj", function()
      local journal_path = vim.g.wiki_root .. '/journal'
      builtin.live_grep({
        cwd = vim.fn.expand(journal_path)
      })
    end, desc = "Find Journal Entries" },
    { "<leader>fo", "<cmd> Telescope oldfiles <CR>", desc = "Telescope Old Files" },

    -- Git Menu
    { "<leader>g", group = "Git" },
    { "<leader>ga", "<cmd> Git add % <CR>", desc = "Git Add (current file)" },
    { "<leader>gb", "<cmd> Gedit HEAD <CR>", desc = "Git Browse Head" },
    { "<leader>gc", "<cmd> Git commit <CR>", desc = "Git Commit" },
    { "<leader>gl", "<cmd> Merginal <CR>", desc = "Open Merginal" },
    { "<leader>gm", "<cmd> Git difftool -y master <CR>", desc = "Git Diff Master" },
    { "<leader>gn", "<cmd> Git difftool -y main <CR>", desc = "Git Diff Main" },
    { "<leader>g3", internal.ThreeWayDiff, desc = "Three-way diff (base + current + other branch)" },
    { "<leader>gp", "<cmd> Gitsigns preview_hunk <CR>", desc = "Preview Hunk" },
    { "<leader>gs", "<cmd> Git <CR>", desc = "Git Status" },
    { "<leader>gt", "<cmd> Gitsigns toggle_current_line_blame <CR>", desc = "Toggle Current Line Blame" },

  })

-- Navigate vim panes better
vim.keymap.set('n', '<c-k>', ':wincmd k<CR>')
vim.keymap.set('n', '<c-j>', ':wincmd j<CR>')
vim.keymap.set('n', '<c-h>', ':wincmd h<CR>')
vim.keymap.set('n', '<c-l>', ':wincmd l<CR>')

vim.keymap.set('n', '<leader>t', '<cmd>Neotree toggle<CR>', { desc = "Toggle Neotree" })

-- vim.keymap.set('n', '<leader>h', ':nohlsearch<CR>')

-- Thesaurus completion.
-- The default <C-X><C-T> cannot be used because <C-X> is taken by the
-- WordStar Diamond cursor-down mapping (lua/vimstar/internal.lua:97).
-- <C-t> is used instead; it previously indented the current line in Insert mode.
-- Calls internal.thesaurus_complete() which bypasses nvim-cmp so the result is
-- always thesaurus synonyms, not cmp's buffer/LSP results.
vim.keymap.set("i", "<C-t>", function()
  require("vimstar.internal").thesaurus_complete()
end, { noremap = true, silent = true, desc = "Thesaurus completion" })
