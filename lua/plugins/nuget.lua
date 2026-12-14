return {
  'miikka-valkonen/nuget.nvim',
  cmd = {
    'NuGetInstall',
    'NuGetRemove',
    'NuGetClearCache',
  },
  config = function()
    require('nuget').setup {
      keys = {},
      dotnet = {
        -- can be "parse" or "dotnet"
        method = 'dotnet',
      },
    }
  end,
}
