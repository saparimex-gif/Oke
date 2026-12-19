#!/usr/bin/env bash
set -euo pipefail

ROM_VERSION="${ROM_VERSION:-1.0-A9}"
OVERLAY_DIR="${GITHUB_WORKSPACE:-$(pwd)}/overlay/TOS"
EXT_DIR="$HOME/tos/extracted"
MNT_DIR="$HOME/tos/mnt"
OUT_DIR="$HOME/tos/out"
PROP_TMP="$HOME/tos/tos.prop"

mkdir -p "$OVERLAY_DIR" "$OUT_DIR"

cat <<EOF > "$PROP_TMP"

# === TOS Mod (AEX v6.7 - ugglite) ===
ro.tos.version=$ROM_VERSION
ro.tos.codename=TOS
ro.build.display.id=TOS-$ROM_VERSION-AEX
ro.config.low_ram=true
dalvik.vm.heapstartsize=8m
dalvik.vm.heapgrowthlimit=128m
dalvik.vm.heapsize=256m
EOF

DAT_BR=$(find "$EXT_DIR" -maxdepth 3 -name "system.new.dat.br" | head -n 1 || true)
TRANS_LIST=$(find "$EXT_DIR" -maxdepth 3 -name "system.transfer.list" | head -n 1 || true)

if [ -z "$DAT_BR" ] || [ -z "$TRANS_LIST" ]; then
  echo "system.new.dat.br atau system.transfer.list tidak ditemukan."
  exit 1
fi

brotli -d "$DAT_BR" -o "$HOME/tos/system.new.dat"
python3 "$HOME/tools/bin/sdat2img.py" "$TRANS_LIST" "$HOME/tos/system.new.dat" "$HOME/tos/system.img"

sudo mount -o loop "$HOME/tos/system.img" "$MNT_DIR"

for bp in "$MNT_DIR/system/build.prop" "$MNT_DIR/build.prop"; do
  if [ -f "$bp" ]; then
    cat "$PROP_TMP" | sudo tee -a "$bp" >/dev/null
  fi
done

if [ -f "$OVERLAY_DIR/bootanimation.zip" ]; then
  sudo mkdir -p "$MNT_DIR/system/media"
  sudo cp "$OVERLAY_DIR/bootanimation.zip" "$MNT_DIR/system/media/bootanimation.zip"
  sudo chmod 644 "$MNT_DIR/system/media/bootanimation.zip"
  if [ -d "$MNT_DIR/media" ]; then
    sudo cp "$OVERLAY_DIR/bootanimation.zip" "$MNT_DIR/media/bootanimation.zip"
    sudo chmod 644 "$MNT_DIR/media/bootanimation.zip"
  fi
fi

if [ -d "$OVERLAY_DIR/extra" ]; then
  sudo cp -r "$OVERLAY_DIR/extra/." "$MNT_DIR/"
fi

sudo umount "$MNT_DIR"

rm -f "$EXT_DIR/system.new.dat.br" "$EXT_DIR/system.new.dat" "$EXT_DIR/system.patch.dat"
img2simg "$HOME/tos/system.img" "$EXT_DIR/system.img"

(
  cd "$EXT_DIR"
  zip -rq "$OUT_DIR/TOS-ugglite-AEX-v6.7.zip" .
)

ls -lh "$OUT_DIR/TOS-ugglite-AEX-v6.7.zip"
