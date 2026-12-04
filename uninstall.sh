#!/usr/bin/env bash
set -euo pipefail
[[ $EUID != 0 ]] || exit 1
state="$HOME/.local/state/blackarch-larper"
backup=${1:-$(find "$state" -mindepth 1 -maxdepth 1 -type d -name 'backup.*' -printf '%T@ %p\n' | sort -nr | head -1 | cut -d' ' -f2-)}
[[ -n $backup && -f $backup/manifest && $(realpath "$backup") == "$state/backup."* ]] || { echo 'Invalid or empty backup'; exit 1; }
read -rp "Restore $backup? [y/N] " answer
[[ $answer == y || $answer == Y ]] || exit 0
restart=0
if grep -q '^.config/plasma-org.kde.plasma.desktop-appletsrc$' "$backup/manifest"; then systemctl --user stop plasma-plasmashell.service; restart=1; fi
while IFS= read -r rel; do
 case $rel in .config/*|.local/share/*) ;; *) exit 1;; esac
 [[ /$rel/ != */../* ]] || exit 1
 rm -rf -- "$HOME/$rel"
 if [[ -e $backup/files/$rel || -L $backup/files/$rel ]]; then mkdir -p "$HOME/$(dirname "$rel")"; cp -a -- "$backup/files/$rel" "$HOME/$rel"; fi
done < <(tac "$backup/manifest")
if ((restart)); then systemctl --user start plasma-plasmashell.service; fi
echo 'Restored. Log out and back in. Installed packages were retained.'
