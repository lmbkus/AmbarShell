if !has('syntax') | finish | endif
if exists('+termguicolors') && ($COLORTERM =~# 'truecolor\|24bit' || $TERM =~# 'kitty')
  set termguicolors
endif
set background=dark
syntax enable
let g:colors_name = 'sunset'
hi Normal       guifg=#f6e5d1 guibg=NONE    ctermfg=7    ctermbg=NONE
hi NormalNC     guifg=#e4cbb5 guibg=NONE
hi EndOfBuffer  guifg=#49362b guibg=NONE
hi LineNr       guifg=#a08673 guibg=NONE    ctermfg=8
hi CursorLineNr guifg=#ffbc71 guibg=NONE    ctermfg=11 gui=bold
hi CursorLine   guibg=#2e231d gui=NONE      cterm=NONE
hi Comment      guifg=#bb9c86 gui=italic    ctermfg=8
hi Constant     guifg=#f6b695 ctermfg=13
hi String       guifg=#c5d491 ctermfg=10
hi Number       guifg=#e8abb7 ctermfg=13
hi Identifier   guifg=#f2cfaa ctermfg=7
hi Function     guifg=#ffbe75 ctermfg=11 gui=bold
hi Type         guifg=#9fcdb9 ctermfg=6
hi PreProc      guifg=#ffc978 ctermfg=11
hi Statement    guifg=#ff895c ctermfg=9 gui=bold
hi Special      guifg=#ffdc98 ctermfg=3
hi Operator     guifg=#ffb460 ctermfg=3
hi Delimiter    guifg=#ddbd9b ctermfg=7
hi MatchParen   guibg=#704532 guifg=#fff3d8 gui=bold
hi Visual       guibg=#68422e guifg=#fff2db ctermbg=8
hi Search       guibg=#ffb460 guifg=#191615 ctermbg=11 ctermfg=0
hi IncSearch    guibg=#ff895c guifg=#191615
hi ErrorMsg     guifg=#ff7862 ctermfg=9
hi WarningMsg   guifg=#f7c578 ctermfg=11
hi VertSplit    guifg=#76513c guibg=NONE
hi StatusLine   guibg=#3b2b23 guifg=#ffdab4 gui=bold cterm=bold
hi StatusLineNC guibg=#2c231f guifg=#b99f83 gui=NONE
hi Pmenu        guibg=#32251f guifg=#ffdfb6
hi PmenuSel     guibg=#ffb460 guifg=#171413
hi AmbarTag     guibg=#ffb460 guifg=#191615 gui=bold ctermbg=3 ctermfg=0
hi AmbarCode    guibg=#452f22 guifg=#ffcf9d gui=bold ctermbg=8 ctermfg=7
hi AmbarBar     guibg=#2e2420 guifg=#eedac2 ctermbg=0 ctermfg=7
hi AmbarMark    guifg=#ffb460 gui=bold ctermfg=3
if has('nvim')
  hi! link WinSeparator VertSplit
  hi! link FloatBorder AmbarMark
  hi NormalFloat guibg=#271f1c guifg=#ffe6c7
  hi SignColumn guibg=NONE
  hi DiagnosticError guifg=#ff7862
  hi DiagnosticWarn guifg=#f7c578
  hi DiagnosticHint guifg=#b7ca86
endif
