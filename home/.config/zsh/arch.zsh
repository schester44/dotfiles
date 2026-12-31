# Arch only: pacman shortcuts.
[[ -f /etc/arch-release ]] || return 0

alias pacadd="sudo pacman -S --needed"
alias pacrm="sudo pacman -Rns"

# Pick packages to install from a fuzzy list (tab selects several)
pacfzf() {
  local -a pkgs
  pkgs=(${(f)"$(pacman -Slq | fzf --multi --query "$*" \
    --preview 'pacman -Si {1}' --preview-window 'down:65%:wrap' \
    --bind 'alt-p:toggle-preview,alt-j:preview-down,alt-k:preview-up')"})
  (( ${#pkgs} )) || return 0
  sudo pacman -S --needed "${pkgs[@]}"
}
