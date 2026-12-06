#!/bin/zsh
# Game DJ: flash a brand-new ESP32-CAM with the latest published firmware.
# Usage: curl -s https://raw.githubusercontent.com/ajrumph/gamedj-updates/main/esp32cam/flash.sh | zsh
# Keep the IO0-to-GND bridge on until it says Hard resetting (not needed on a programmer board with a BOOT button).
B=https://raw.githubusercontent.com/ajrumph/gamedj-updates/main/esp32cam
D=$(mktemp -d); cd "$D" || exit 1
APP=$(curl -s "$B/manifest.json" | sed -E 's/.*"url" *: *"([^"]*)".*/\1/')
VER=$(echo "$APP" | sed -E 's/.*GameWatchingDJ-(.*)\.bin/\1/')
echo "== Latest firmware: $VER =="
curl -sfo app.bin "$APP" && curl -sfo bootloader.bin "$B/boot/bootloader.bin" && curl -sfo partitions.bin "$B/boot/partitions.bin" && curl -sfo boot_app0.bin "$B/boot/boot_app0.bin" || { echo "Download failed. Check your internet and try again."; exit 1; }
PORT=$(ls /dev/cu.* 2>/dev/null | grep -E 'usbserial|wchusbserial|usbmodem' | head -1)
if [ -z "$PORT" ]; then echo "No board found. Check the USB cable or programmer board."; exit 1; fi
echo "== Board on $PORT =="
ESPTOOL=$(find ~/Library/Arduino15/packages/esp32/tools/esptool_py -name 'esptool*' -type f 2>/dev/null | grep -v '\.py$' | head -1)
if [ -z "$ESPTOOL" ]; then
  if command -v esptool.py >/dev/null 2>&1; then ESPTOOL=esptool.py
  elif command -v esptool >/dev/null 2>&1; then ESPTOOL=esptool
  else echo "esptool not found. Run: pip3 install esptool   then run this again."; exit 1; fi
fi
echo "== Wiping the board =="
"$ESPTOOL" --chip esp32 --port "$PORT" --baud 460800 erase_flash || exit 1
echo "== Flashing $VER =="
"$ESPTOOL" --chip esp32 --port "$PORT" --baud 460800 write_flash --flash_mode dio --flash_freq 80m --flash_size 4MB 0x1000 bootloader.bin 0x8000 partitions.bin 0xe000 boot_app0.bin 0x10000 app.bin || exit 1
echo ""
echo "== Done: firmware $VER. Remove the bridge (if used), then unplug and replug the cam. =="
