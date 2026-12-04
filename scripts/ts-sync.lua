-- Run via `nvim --headless -c 'luafile scripts/ts-sync.lua'`: finishes/repairs the
-- ensure list from after/plugin/treesitter.lua, then updates all parsers.
local ts = require('nvim-treesitter')
local site = vim.fn.stdpath('data') .. '/site'

-- the .so lands before parser-info/<lang>.revision, and update() asserts on the latter;
-- an interrupted install leaves only the .so, which get_installed() still counts
local function complete(lang)
    return vim.uv.fs_stat(('%s/parser/%s.so'):format(site, lang)) ~= nil
        and vim.uv.fs_stat(('%s/parser-info/%s.revision'):format(site, lang)) ~= nil
end

-- an error here would leave headless nvim idling forever instead of failing setup.sh
local ok, err = xpcall(function()
    local broken = vim.tbl_filter(function(l) return not complete(l) end, vim.g.ts_ensure or {})
    if #broken > 0 then
        -- joins the startup install for a lang already in flight rather than racing it
        ts.install(broken, { force = true }):wait(300000)
    end
    ts.update():wait(300000)
end, debug.traceback)

if not ok then
    io.stderr:write('treesitter: ' .. tostring(err) .. '\n')
    vim.cmd('cquit 1')
end
vim.cmd('qall')
