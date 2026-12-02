-- Notes plugins: obsidian.nvim

local work = vim.fn.expand("~/work")
local personal = "/mnt/c/Users/dkolbbond/Documents/notes/vault"

-- Vaults live in Linux, so open them in the WSLg Obsidian app. vim.ui.open
-- defaults to wslview here, which would hand the note to the Windows app and
-- its separate C: clone.
local function open_linux(uri)
    vim.ui.open(uri, { cmd = { "xdg-open" } })
end

local vaults = { work .. "/kolbbond-analysis/notebook", work .. "/cable-physics/wiki", personal }

local function vault_root(buf)
    return vim.fs.root(buf or 0, ".obsidian")
end

local function map(lhs, sub, desc)
    return { lhs, "<cmd>Obsidian " .. sub .. "<cr>", desc = desc }
end

return {
    {
        "obsidian-nvim/obsidian.nvim",
        version = "*",
        -- load for markdown in any vault (dir with .obsidian/), not just the named ones
        init = function()
            vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile" }, {
                group = vim.api.nvim_create_augroup("kolbbond_obsidian_load", { clear = true }),
                pattern = "*.md",
                callback = function(ev)
                    if vault_root(ev.buf) then
                        require("lazy").load({ plugins = { "obsidian.nvim" } })
                        return true
                    end
                end,
            })
        end,
        cmd = "Obsidian",
        keys = {
            map("<leader>oo", "quick_switch", "Obsidian: switch note"),
            map("<leader>os", "search", "Obsidian: grep vault"),
            map("<leader>on", "new", "Obsidian: new note"),
            map("<leader>oN", "new_from_template", "Obsidian: new from template"),
            map("<leader>ot", "today", "Obsidian: today"),
            map("<leader>oy", "yesterday", "Obsidian: yesterday"),
            map("<leader>od", "dailies", "Obsidian: daily notes"),
            map("<leader>ob", "backlinks", "Obsidian: backlinks"),
            map("<leader>ol", "links", "Obsidian: links in note"),
            map("<leader>og", "tags", "Obsidian: tags"),
            map("<leader>oT", "template", "Obsidian: insert template"),
            map("<leader>op", "paste_img", "Obsidian: paste image"),
            map("<leader>or", "rename", "Obsidian: rename note + links"),
            map("<leader>oa", "open", "Obsidian: open in app"),
            map("<leader>ow", "workspace", "Obsidian: switch vault"),
        },
        opts = {
            legacy_commands = false,
            workspaces = {
                { name = "analysis", path = vaults[1] },
                { name = "cable", path = vaults[2] },
                {
                    name = "personal",
                    path = personal,
                    overrides = {
                        -- only the Windows app has this vault open
                        open = { func = vim.ui.open },
                        daily_notes = { folder = "journal", date_format = "YYYY/MM/YYMMDD", template = "daily.md" },
                        templates = { folder = "templates" },
                        attachments = { folder = "assets" },
                    },
                },
                -- any other vault, e.g. worktree clones
                {
                    name = "vault",
                    path = function()
                        return vault_root() or vim.fn.expand("%:p:h")
                    end,
                },
            },
            -- Match Obsidian: filename is the title, no frontmatter injected on save.
            note_id_func = function(title)
                return title and title:gsub("[/\\:]", "-") or tostring(os.time())
            end,
            frontmatter = { enabled = false },
            new_notes_location = "current_dir",
            link = { style = "wiki", auto_update = true },
            picker = { name = "telescope.nvim" },
            templates = { folder = "Templates" },
            daily_notes = { folder = "Daily", date_format = "YYYY-MM-DD", template = "Daily.md", default_tags = {} },
            attachments = { folder = "figures" },
            ui = { enable = false }, -- render-markdown owns rendering
            footer = { enabled = false },
            open = { func = open_linux },
        },
    },
}
