#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
umask 022
[[ $EUID != 0 ]] || { echo 'Run without sudo.' >&2; exit 1; }
base=$(cd -P "$(dirname "$0")" && pwd)
action=${1:---install}
case "$action" in
    --install|--update|--prepare) [[ $# -le 2 ]] || exit 64 ;;
    --rollback|--remove) [[ $# == 1 ]] || exit 64 ;;
    --control-package) [[ $# == 1 ]] || exit 64; exec "$base/Installer/package.sh" --stage ;;
    --activate) [[ $# == 1 ]] || exit 64; exec "$base/Installer/activate.sh" ;;
    *) echo 'Usage: ./install.sh [--install|--prepare|--update] [Boreal.app] | --rollback | --remove | --control-package | --activate' >&2; exit 64 ;;
esac
source=${2:-"$base/build/Boreal.app"}
if [[ $action == --install && $# -le 1 && ! -e "$source" && ! -L "$source" ]]; then
    "$base/build.sh"
fi
if [[ $action == --remove ]]; then
    echo "Quit Boreal and disable Open at login in its settings first."
    read -r -p "Type REMOVE to move Boreal to Trash: " answer
    [[ $answer == REMOVE ]] || exit 0
fi
exec /usr/bin/swift "$base/Installer/Monitor.swift" "$action" "$source" "$HOME/Applications"
