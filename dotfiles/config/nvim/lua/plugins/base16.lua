-- Noctalia writes its palette to lua/matugen.lua (community "neovim" template).
-- This file replaces LazyVim's tokyonight default with that palette and reloads
-- it when Noctalia's hook sends SIGUSR1 to running nvim instances.
local function apply_matugen()
  package.loaded['matugen'] = nil
  local ok, matugen = pcall(require, 'matugen')
  if ok then matugen.setup() end
end

return {
  { 'folke/tokyonight.nvim', enabled = false },
  {
    'RRethy/base16-nvim',
    lazy = false,
    priority = 1000,
    config = function()
      vim.api.nvim_create_autocmd('Signal', {
        pattern = 'SIGUSR1',
        callback = function() vim.schedule(apply_matugen) end,
      })
    end,
  },
  { 'LazyVim/LazyVim', opts = { colorscheme = apply_matugen } },
}
