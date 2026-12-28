let s:root = expand('<sfile>:p:h')
let s:loaded = ''
function! s:RefreshAmbar() abort
  let l:path = resolve(s:root . '/active/sunset.vim')
  let l:palette = s:root . '/active/palette.json'
  if !filereadable(l:palette) || !filereadable(l:path)
    return
  endif
  let l:signature = l:path . string(readfile(l:palette))
  if l:signature !=# s:loaded
    execute 'source ' . fnameescape(l:path)
    let s:loaded = l:signature
  endif
endfunction
call s:RefreshAmbar()
augroup AmbarPalette
  autocmd!
  autocmd FocusGained,CursorHold * call <SID>RefreshAmbar()
augroup END
