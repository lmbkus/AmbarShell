local root = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':h')
vim.cmd('source ' .. vim.fn.fnameescape(root .. '/sunset.vim'))
vim.g.mapleader = ' '
local opt = vim.opt
opt.number = true
opt.cursorline = true
opt.signcolumn = 'yes'
opt.showmode = false
opt.laststatus = 3
opt.scrolloff = 5
opt.splitright, opt.splitbelow = true, true
opt.ignorecase, opt.smartcase = true, true
opt.timeoutlen = 550
opt.listchars = { tab = '› ', trail = '·' }
opt.fillchars = { eob = ' ', vert = '│' }
local names = {n='NORMAL', i='INSERT', v='VISUAL', V='V-LINE', R='REPLACE',
                 c='COMMAND', t='TERMINAL', ['\22']='V-BLOCK'}
function _G.AmbarMode()
  return names[vim.fn.mode()] or vim.fn.mode():upper()
end
opt.statusline = '%#AmbarTag#  %{v:lua.AmbarMode()}  %#AmbarBar#  %<%f %m%r%=' ..
                 '%#AmbarCode#  %y  %#AmbarBar#  %l:%c   %#AmbarTag#  %p%%  '
local map = vim.keymap.set
map('n', '<leader>w', '<cmd>write<cr>', {desc='Save file'})
map('n', '<leader>e', '<cmd>Explore<cr>', {desc='Browse files'})
map('n', '<leader>o', ':edit ', {desc='Open by path'})
map('n', '<leader>b', '<cmd>ls<cr>:buffer ', {desc='Switch buffer'})
map('n', '<leader>h', '<cmd>nohlsearch<cr>', {desc='Clear search'})
map('n', '<leader>t', '<cmd>belowright 11split | terminal<cr>i', {desc='Terminal'})
map('t', '<Esc><Esc>', '<C-\\><C-n>', {desc='Return to normal mode'})
local group = vim.api.nvim_create_augroup('Ambar', {clear=true})
vim.api.nvim_create_autocmd('TextYankPost', {
  group=group, callback=function() vim.highlight.on_yank({higroup='Search',timeout=120}) end
})
vim.api.nvim_create_autocmd('VimEnter', {group=group,once=true,callback=function()
  if vim.fn.argc() ~= 0 or #vim.api.nvim_list_uis()==0 or vim.o.lines < 20 or
    vim.o.columns < 54 or vim.bo.buftype ~= '' or vim.bo.modified or
    vim.api.nvim_buf_get_name(0) ~= '' or vim.api.nvim_buf_line_count(0)>1 or
    vim.api.nvim_get_current_line() ~= '' then return end
  local b = vim.api.nvim_create_buf(false,true)
  vim.api.nvim_set_current_buf(b)
  vim.bo[b].bufhidden='wipe'
  vim.wo.number=false
  vim.wo.relativenumber=false
  vim.wo.cursorline=false
  vim.wo.signcolumn='no'
  local lines = {
    {'       ▂      ▄     ▃         ','Comment'},
    {'  ▃ ▅ ▄█▃  ▆ ▄█▂ ▄ ▇█ ▄  ▅ ▂  ','Statement'},
    {'▂▅█▆█████▇██████████████▅███▆▃','AmbarMark'},
    {'','Normal'}, {'A M B A R     /     NVIM','AmbarMark'},
    {'','Normal'}, {'  n    New file                ','Normal'},
    {'  e    Browse files            ','Normal'},
    {'  o    Open by path            ','Normal'},
    {'  r    Recent files            ','Normal'},
    {'  q    Quit                    ','Comment'},
  }
  local out={}
  local top=math.max(0,math.floor((vim.o.lines-#lines-3)/2))
  for _=1,top do table.insert(out,'') end
  for _,item in ipairs(lines) do
    local pad=math.max(0,math.floor((vim.o.columns-vim.fn.strdisplaywidth(item[1]))/2))
    table.insert(out,string.rep(' ',pad)..item[1])
  end
  vim.api.nvim_buf_set_lines(b,0,-1,false,out)
  for i,item in ipairs(lines) do
    vim.api.nvim_buf_add_highlight(b,-1,item[2],top+i-1,0,-1)
  end
  vim.bo[b].modifiable=false
  local function key(lhs,rhs) map('n',lhs,rhs,{buffer=b,nowait=true}) end
  key('n','<cmd>enew<cr>i')
  key('e','<cmd>Explore<cr>')
  key('o',':edit ')
  key('r','<cmd>browse oldfiles<cr>')
  key('q','<cmd>quit<cr>')
  vim.api.nvim_create_autocmd('BufLeave',{group=group,buffer=b,once=true,callback=function()
    vim.wo.number=true
    vim.wo.cursorline=true
    vim.wo.signcolumn='yes'
  end})
end})
