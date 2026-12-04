#!/bin/sh
# Vexaronet - odinstalovani (data zustanou, pokud je nesmazete rucne)
PREFIX="${VEXARONET_PREFIX:-$HOME/.local/share/vexaronet}"
DATA="${VEXARONET_DATA:-$HOME/.local/share/vexaronet-data}"
APPS="${VEXARONET_APPS:-$HOME/.local/share/applications}"
rm -f "$APPS/vexaronet.desktop"
rm -rf "$PREFIX"
echo "Program odinstalovan. Vase data zustala ve slozce $DATA (smazete ji prikazem: rm -rf $DATA)."
