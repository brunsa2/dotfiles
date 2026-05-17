" ─── basics ──────────────────────────────────────────────────────────────────
set encoding=utf-8
filetype plugin indent on " load filetype-specific indent/plugins (must be on)
syntax on

" ─── display ──────────────────────────────────────────────────────────────────
set number " line numbers
set relativenumber " relative numbers (easier j/k jumps)
set termguicolors " 24-bit color in modern terminals
set scrolloff=5 " keep 5 lines visible above/below cursor
set wildmenu " enhanced command-line completion
set splitbelow " new horizontal splits open below
set splitright " new vertical splits open right

" ─── indentation ──────────────────────────────────────────────────────────────
set expandtab " spaces, not tabs
set tabstop=2 " tab = 2 spaces
set shiftwidth=2 " indent = 2 spaces
set autoindent " copy indent from previous line
" (filetype indent rules above override per-language)

" ─── search ───────────────────────────────────────────────────────────────────
set hlsearch " highlight matches
set incsearch " highlight as you type
set ignorecase " case-insensitive search...
set smartcase " ...unless query has uppercase

" ─── usability ────────────────────────────────────────────────────────────────
set mouse=a " mouse in all modes
set clipboard=unnamed,unnamedplus " yank/paste to system clipboard (mac+linux)
set backspace=indent,eol,start " sensible backspace
set hidden " switch buffers without saving

" ─── persistent undo ──────────────────────────────────────────────────────────
" Undo history survives across sessions, stored in ~/.vim/undo.
if !isdirectory($HOME . '/.vim/undo')
  call mkdir($HOME . '/.vim/undo', 'p', 0700)
endif
set undofile
set undodir=~/.vim/undo
