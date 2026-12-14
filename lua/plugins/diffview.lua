local function git_output(args)
  local result = vim.fn.systemlist { 'git', unpack(args) }
  if vim.v.shell_error ~= 0 or #result == 0 then
    return nil
  end

  return result[1]
end

local function url_encode(value)
  return value:gsub('[^%w%-_%.~]', function(character)
    return string.format('%%%02X', string.byte(character))
  end)
end

local function open_pull_request()
  local branch = git_output { 'branch', '--show-current' }
  if not branch then
    vim.notify('Could not determine the current Git branch', vim.log.levels.ERROR)
    return
  end

  local remote = git_output { 'config', '--get', 'branch.' .. branch .. '.remote' }
  if not remote or remote == '.' then
    vim.notify('The current branch has no remote', vim.log.levels.ERROR)
    return
  end

  local remote_url = git_output { 'remote', 'get-url', remote }
  if not remote_url then
    vim.notify('Could not determine the current Git remote URL', vim.log.levels.ERROR)
    return
  end

  local organization, project, repository = remote_url:match 'dev%.azure%.com/([^/]+)/([^/]+)/_git/([^/?]+)'
  if not organization then
    local ssh_organization, ssh_project, ssh_repository = remote_url:match 'ssh%.dev%.azure%.com:v3/([^/]+)/([^/]+)/([^/?]+)'
    organization, project, repository = ssh_organization, ssh_project, ssh_repository
  end

  if not organization then
    vim.notify('The Git remote is not an Azure DevOps remote', vim.log.levels.ERROR)
    return
  end

  repository = repository:gsub('%.git$', '')
  local default_branch = git_output { 'symbolic-ref', '--short', 'refs/remotes/' .. remote .. '/HEAD' }
  default_branch = default_branch and default_branch:gsub('^[^/]+/', '') or 'main'
  local url = string.format(
    'https://dev.azure.com/%s/%s/_git/%s/pullrequestcreate?sourceRef=%s&targetRef=%s',
    url_encode(organization),
    url_encode(project),
    url_encode(repository),
    url_encode('refs/heads/' .. branch),
    url_encode('refs/heads/' .. default_branch)
  )

  vim.fn.jobstart({ 'xdg-open', url }, { detach = true })
end

return {
  'sindrets/diffview.nvim',
  keys = {
    { '<leader>gd', ':DiffviewOpen<CR>', desc = '[D]iffview', silent = true },
  },
  opts = {
    enhanced_diff_hl = false,
    keymaps = {
      file_panel = {
        {
          'n',
          'C',
          ':G commit<Bar>wincmd J<CR>',
          { desc = 'Commit staged changes' },
        },
        {
          'n',
          'A',
          ':G commit --amend<Bar>wincmd J<CR>',
          { desc = 'Amend the last commit' },
        },
        {
          'n',
          'P',
          ':G push<CR>',
          { desc = 'Push changes to remote' },
        },
        {
          'n',
          'O',
          open_pull_request,
          { desc = 'Open Azure DevOps pull request' },
        },
        {
          'n',
          'W',
          ':tabclose',
          { desc = 'Close diffview' },
        },
      },
    },
  },
}
