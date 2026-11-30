return {
      'nvim-lualine/lualine.nvim',
      dependencies = { 'nvim-tree/nvim-web-devicons' },
      config = function()
        require("lualine").setup({
          options = {
            icons_enabled = true,
            theme = "auto",
            -- component_separators = { left = "|", right = "|" },
            -- section_separators = { left = "|", right = "|" },
            -- section_separators = { left = '', right = '' },
            -- component_separators = { left = '', right = '' },
            component_separators = { left = '', right = '' },
            section_separators = { left = '', right = '' },
          },
          sections = {
            lualine_a = { "mode" },
            lualine_b = { "branch" },
            lualine_c = {
              "filename",
              {
                (function()
                  -- Cache by buffer + changedtick so we don't rescan on every redraw.
                  local cache = {}
                  return function()
                    local buf = vim.api.nvim_get_current_buf()
                    local tick = vim.api.nvim_buf_get_changedtick(buf)
                    local entry = cache[buf]
                    if entry and entry.tick == tick then
                      return entry.text
                    end

                    local count
                    local first = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]
                    if first and first:match("^%-%-%-+%s*$") then
                      local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
                      local start_line = 1
                      for i = 2, #lines do
                        if lines[i]:match("^%-%-%-+%s*$") then
                          start_line = i + 1
                          break
                        end
                      end
                      if start_line == 1 then
                        -- No closing delimiter: count the whole buffer.
                        count = vim.fn.wordcount().words
                      else
                        count = 0
                        for i = start_line, #lines do
                          for _ in (lines[i] or ""):gmatch("%S+") do
                            count = count + 1
                          end
                        end
                      end
                    else
                      -- Fast path: no front matter, use Vim's built-in count.
                      count = vim.fn.wordcount().words
                    end

                    local text = count .. " words"
                    cache[buf] = { tick = tick, text = text }
                    return text
                  end
                end)(),
              },
            },
            lualine_x = { 
              "filetype",
              {
              "fileformat",
              symbols = {
                unix = '', -- e712
                dos = '',  -- e70f
                mac = '',  -- e711
              }
             },
                {
                    require("vimstar.blocks").get_status
                },
            },
            lualine_y = { "progress" },
            lualine_z = { "location" },
          },
          tabline = {
            lualine_a = {'buffers'},
            lualine_b = {},
            lualine_c = {},
            lualine_x = {},
            lualine_y = {},
            lualine_z = {'tabs'}
          },
          extensions = { "lazy", "fugitive" },
          winbar = {
            lualine_a = {
              {
                "filename",
                path = 2
              }
            },
            lualine_b = {},
            lualine_c = {},
            lualine_x = {},
            lualine_y = {},
            lualine_z = {}
          }
        })
      end,
}
