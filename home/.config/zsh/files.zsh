# Files and navigation: eza listings, zoxide as cd, yazi, fuzzy finders.

if command -v eza &> /dev/null; then
  alias ls='eza -lh --group-directories-first --icons=auto'
  alias lsa='ls -a'
  alias lt='eza --tree --level=2 --long --icons --git'
  alias lta='lt -a'
fi

if command -v zoxide &> /dev/null; then
  eval "$(zoxide init zsh --cmd cd)"
fi

# y: run yazi and cd into the directory it was in when you quit (q; Q quits without cd)
function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  command yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd < "$tmp"
  [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
  rm -f -- "$tmp"
}
cdd() {
  local dir
  dir="$(fd -t d . "${1:-.}" | fzf)" || return
  cd "$dir"
}

ff() {
  local file
  file="$(fd -t f . "${1:-.}" | fzf)" || return
  nvim "$file"
}
