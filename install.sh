#!/usr/bin/env bash
# Install (or remove) Script Runner.
#   ./install.sh               install into ~/.local
#   PREFIX=/usr/local ./install.sh   install system-wide (use sudo)
#   ./install.sh --uninstall
set -e

PREFIX=${PREFIX:-$HOME/.local}
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
bin="$PREFIX/bin/run"
bashc="$PREFIX/share/bash-completion/completions/run"
zshc="$PREFIX/share/zsh/site-functions/_run"
cfgdir=${XDG_CONFIG_HOME:-$HOME/.config}/run

if [ "${1:-}" = "--uninstall" ]; then
  rm -fv "$bin" "$bashc" "$zshc"
  echo "Your config in $cfgdir was left alone."
  exit 0
fi

mkdir -p "$PREFIX/bin" "$(dirname "$bashc")" "$(dirname "$zshc")"
install -m 755 "$here/run" "$bin"
install -m 644 "$here/completions/run.bash" "$bashc"
install -m 644 "$here/completions/_run" "$zshc"
echo "installed: $bin"

if [ ! -e "$cfgdir/config" ]; then
  mkdir -p "$cfgdir"
  install -m 644 "$here/examples/config" "$cfgdir/config"
  echo "created:   $cfgdir/config"
fi

case ":$PATH:" in
  *":$PREFIX/bin:"*) ;;
  *) echo
     echo "note: $PREFIX/bin is not on your PATH. Add this to ~/.bashrc:"
     echo "      export PATH=\"$PREFIX/bin:\$PATH\"" ;;
esac

echo
echo "Done. Open a new terminal (or run: hash -r) and try:  run --help"
echo "zsh users: make sure $PREFIX/share/zsh/site-functions is in your fpath for tab completion."
