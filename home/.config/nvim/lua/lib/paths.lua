-- The Obsidian vault lives in a different place on each host. Set
-- $OBSIDIAN_VAULT (e.g. in ~/.zshrc.local) to override; otherwise the first of
-- these that exists wins.
local vault_candidates = {
  '~/Documents/vaults/primary', -- macOS
  '~/vaults/primary', -- remote boxes (Syncthing)
}

local function find_vault()
  if vim.env.OBSIDIAN_VAULT and vim.env.OBSIDIAN_VAULT ~= '' then
    return vim.env.OBSIDIAN_VAULT
  end
  for _, path in ipairs(vault_candidates) do
    if vim.fn.isdirectory(vim.fn.expand(path)) == 1 then
      return path
    end
  end
  return vault_candidates[1]
end

return {
  vault = find_vault(),
}
