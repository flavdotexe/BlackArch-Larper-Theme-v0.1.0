#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
[[ $EUID != 0 ]] || { echo 'Run as your desktop user.'; exit 1; }
command -v sddm-greeter-qt6 >/dev/null || { echo 'Install SDDM with Qt 6 support first.'; exit 1; }
src=sddm/fallbackReal
dst=/usr/share/sddm/themes/blackarch-larper
conf=/etc/sddm.conf.d/99-blackarch-larper.conf
[[ -f $src/Main.qml && -f $src/background.png ]] || exit 1
printf 'Install theme in %s and activate via %s?\n' "$dst" "$conf"
read -rp 'Continue? [y/N] ' answer
[[ $answer == y || $answer == Y ]] || exit 0
sudo bash -s -- "$PWD/$src" "$dst" "$conf" <<'ROOT'
set -euo pipefail
src=$1 dst=$2 conf=$3
# Refuse to overwrite an existing installation.
[[ ! -e $dst && ! -L $dst && ! -e $conf && ! -L $conf ]] || { echo 'Theme or configuration already exists. Remove the previous Larper installation first.'; exit 1; }
mkdir -p /etc/sddm.conf.d /usr/share/sddm/themes
trap 'rm -rf -- "$dst"; rm -f -- "$conf"' ERR
mkdir "$dst"
cp -R -- "$src/." "$dst/"
chown -R root:root "$dst"
chmod -R a+rX "$dst"
printf '[Theme]\nCurrent=blackarch-larper\n' > "$conf"
chmod 644 "$conf"
trap - ERR
ROOT
printf 'Installed. Preview before logging out:\n sddm-greeter-qt6 --test-mode --theme %s\n' "$dst"
echo 'Check /etc/sddm.conf and later drop-ins for overriding Current settings. SDDM was not restarted.'
