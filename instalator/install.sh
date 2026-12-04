#!/bin/sh
# Vexaronet - instalace pro Linux (do vaseho uctu, bez root prav)
set -e
D="$(cd "$(dirname "$0")" && pwd)"
SRC=""
for c in "$D/../Vexaronet" "$D/../Vexaronet-lokalni" "$D/../lokalni-aplikace"; do
  if [ -f "$c/Vexaronet.html" ]; then SRC="$c"; break; fi
done
[ -n "$SRC" ] || { echo 'Nenasel jsem slozku "Vexaronet" s aplikaci. Rozbalte cely ZIP a spustte instalaci znovu (pri instalaci ze zdrojaku nejdriv spustte spustit.sh).'; exit 1; }
VERZE="__VERZE__"
PREFIX="${VEXARONET_PREFIX:-$HOME/.local/share/vexaronet}"
DATA="${VEXARONET_DATA:-$HOME/.local/share/vexaronet-data}"
APPS="${VEXARONET_APPS:-$HOME/.local/share/applications}"
echo "Instaluji Vexaronet $VERZE do $PREFIX ..."
mkdir -p "$PREFIX" "$DATA" "$APPS"
rm -rf "$PREFIX/aplikace"
cp -r "$SRC" "$PREFIX/aplikace"
cp "$D/vexaronet.png" "$PREFIX/vexaronet.png"
cp "$D/uninstall.sh" "$PREFIX/uninstall.sh"; chmod +x "$PREFIX/uninstall.sh"
cat > "$PREFIX/vexaronet.sh" <<EOF
#!/bin/sh
HTML="$PREFIX/aplikace/Vexaronet.html"
B="\${VEXARONET_BROWSER:-}"
if [ -z "\$B" ]; then
  for c in google-chrome google-chrome-stable chromium chromium-browser microsoft-edge brave-browser; do
    if command -v "\$c" >/dev/null 2>&1; then B="\$c"; break; fi
  done
fi
if [ -n "\$B" ]; then
  if [ "\$1" = "--dry-run" ]; then echo "\$B --app=file://\$HTML --user-data-dir=$DATA"; exit 0; fi
  exec "\$B" --app="file://\$HTML" --user-data-dir="$DATA" --no-first-run --no-default-browser-check
fi
if [ "\$1" = "--dry-run" ]; then echo "xdg-open \$HTML"; exit 0; fi
exec xdg-open "\$HTML"
EOF
chmod +x "$PREFIX/vexaronet.sh"
cat > "$APPS/vexaronet.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Vexaronet
Comment=Aplikace pro male firmy (lokalni verze)
Exec=$PREFIX/vexaronet.sh
Icon=$PREFIX/vexaronet.png
Terminal=false
Categories=Office;Finance;
EOF
echo 'Hotovo. Vexaronet najdete v nabidce aplikaci. Data se ukladaji v tomto pocitaci, pravidelne delejte zalohu primo v aplikaci.'
