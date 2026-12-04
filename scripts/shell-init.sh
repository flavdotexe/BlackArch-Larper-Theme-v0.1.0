[[ -f ~/.bashrc ]] && source ~/.bashrc
export STARSHIP_CONFIG="$HOME/.config/blackarch-larper/starship.toml"
if [[ $- == *i* ]]; then
 command -v fastfetch >/dev/null && fastfetch --config "$HOME/.config/blackarch-larper/fastfetch/fastfetch.jsonc"
 command -v starship >/dev/null && eval "$(starship init bash)"
fi
