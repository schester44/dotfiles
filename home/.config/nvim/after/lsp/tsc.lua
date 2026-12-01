-- Required for ts-expand-hover.nvim expansion with the TS7 server
return {
  capabilities = { experimental = { hoverVerbosityLevel = true } },
  settings = { ['js/ts'] = { maximumHoverLength = 5000 } },
}
