#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
[[ $EUID != 0 ]] || { echo 'Run as your desktop user, not root.'; exit 1; }
[[ -f /etc/arch-release ]] || { echo 'Arch Linux required.'; exit 1; }
[[ ${XDG_CONFIG_HOME:-$HOME/.config} == "$HOME/.config" && ${XDG_DATA_HOME:-$HOME/.local/share} == "$HOME/.local/share" ]] || { echo 'Custom XDG paths are not supported yet.'; exit 1; }
state="$HOME/.local/state/blackarch-larper"
mkdir -p "$state"
backup=$(mktemp -d "$state/backup.XXXXXXXX")
chmod 700 "$backup"
put() {
 local src=$1 rel=$2 dst="$HOME/$2"
 if [[ -e $dst || -L $dst ]]; then mkdir -p "$backup/files/$(dirname "$rel")"; cp -a -- "$dst" "$backup/files/$rel"; fi
 printf '%s\n' "$rel" >> "$backup/manifest"
 mkdir -p "$(dirname "$dst")"
 rm -rf -- "$dst"
 cp -a -- "$src" "$dst"
}
assets() { put icons/logo-cyberpunks.png .local/share/blackarch-larper/logo-cyberpunks.png; put wallpapers/BlackArch.png .local/share/blackarch-larper/BlackArch.png; }
colors() {
 put colors/DarkUnification.colors .local/share/color-schemes/DarkUnification.colors
 for x in icons/Papirus-Colors{,-Dark}; do put "$x" ".local/share/icons/${x##*/}"; done
 put cursors/DMZ-Red .local/share/icons/DMZ-Red
 put plasma/kdeglobals .config/kdeglobals
 # Preserve input settings unrelated to the cursor.
 local tmp; tmp=$(mktemp); if [[ -f $HOME/.config/kcminputrc ]]; then cp "$HOME/.config/kcminputrc" "$tmp"; fi
 kwriteconfig6 --file "$tmp" --group Mouse --key cursorTheme DMZ-Red
 kwriteconfig6 --file "$tmp" --group Mouse --key cursorSize 32
 put "$tmp" .config/kcminputrc; rm "$tmp"
}
terminal() {
 put fastfetch .config/blackarch-larper/fastfetch
 put starship/starship.toml .config/blackarch-larper/starship.toml
 put konsole/BlackArch.colorscheme .local/share/konsole/BlackArch.colorscheme
 local tmp; tmp=$(mktemp)
 python -c 'import pathlib,sys; print(pathlib.Path("konsole/BlackArch.profile").read_text().replace("@HOME@",sys.argv[1]),end="")' "$HOME" > "$tmp"
 put "$tmp" .local/share/konsole/BlackArch.profile; rm "$tmp"
 put scripts/shell-init.sh .config/blackarch-larper/shell-init.sh
 echo 'Select BlackArch in Konsole. Shell initialization is profile-specific.'
}
panels() {
 local activity tmp
 activity=$(qdbus6 org.kde.ActivityManager /ActivityManager/Activities CurrentActivity 2>/dev/null || true)
 [[ $activity =~ ^[0-9a-fA-F-]{36}$ ]] || { echo 'Cannot detect current Plasma activity. Run inside Plasma.'; return 1; }
 for x in widgets/*; do put "$x" ".local/share/plasma/plasmoids/${x##*/}"; done
 tmp=$(mktemp)
 python - "$HOME" "$activity" "$tmp" <<'PY'
import sys,pathlib
home,activity,out=sys.argv[1:]
s=pathlib.Path('plasma/plasma-org.kde.plasma.desktop-appletsrc').read_text().replace('@HOME@',home).replace('@ACTIVITY@',activity)
pathlib.Path(out).write_text(s)
PY
 systemctl --user stop plasma-plasmashell.service
 put "$tmp" .config/plasma-org.kde.plasma.desktop-appletsrc
 put plasma/plasmashellrc .config/plasmashellrc
 rm "$tmp"
 systemctl --user start plasma-plasmashell.service
}
kwin() { put kwin/kwinrc .config/kwinrc; put kwin/breezerc .config/breezerc; }
sddm() {
 bash scripts/install-sddm.sh
}
printf '\nBLACKARCH LARPER v0.1.0-alpha\n1) Full user theme\n2) Panels and widgets\n3) Colors, icons and cursor\n4) Konsole and shell\n5) KWin effects\n6) Install SDDM theme\n0) Exit\n'
read -rp 'Select: ' choice
case $choice in 1|2|3|4|5|6) ;; *) exit 0;; esac
if [[ $choice == 6 ]]; then
 rmdir "$backup"
 sddm
 exit 0
fi
read -rp 'This replaces selected desktop configuration files. Continue? [y/N] ' answer
[[ $answer == y || $answer == Y ]] || exit 0
if [[ $choice == 1 || $choice == 3 || $choice == 4 ]]; then
 sudo pacman -S --needed ttf-hack ttf-jetbrains-mono-nerd papirus-icon-theme fastfetch starship imagemagick
fi
case $choice in
1) assets; colors; terminal; kwin; panels;;
2) assets; panels;;
3) colors;;
4) terminal;;
5) kwin;;
6) sddm;;
esac
printf 'Backup: %s\nLog out and back in to apply all changes.\n' "$backup"
