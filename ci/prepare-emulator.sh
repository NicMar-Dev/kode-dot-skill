#!/usr/bin/env bash
# Assemble a pinned Linux x86_64 review environment without flashing a device.
set -euo pipefail
mkdir "${1:?pass a new output directory}"
cd "$1"
fetch() {
  curl --fail --location --retry 3 --output "$2" "$1"
  printf '%s  %s\n' "$3" "$2" | sha256sum --check
}
fetch https://github.com/espressif/esp-emulator/releases/download/v1.6.0/esp-emu-1.6.0-x86_64-unknown-linux-gnu.tar.gz \
  esp.tar.gz 702c6b3e10eeca2634c4a760cb7f03997a47cbf30c58fc155c95f7b610402dec
tar -xOzf esp.tar.gz --wildcards '*/esp-emu' > esp-emu
chmod +x esp-emu
base=https://github.com/kodediy/KodeOS/releases/download/v0.1.6
fetch "$base/kodeos-factory-v0.1.6.zip" factory.zip 5d768c0b1f1130650eae62c9f0f056c58ec97163bd8abccddf09cdeb9ad16fbf
fetch "$base/kodeos-v0.1.6.elf" kodeos.elf 5dde1c6a29aacca20f2546097c26dadd7b3f657e4c1842001f179d3fb079ac47
python3 - <<'PY'
from pathlib import Path
from zipfile import ZipFile

# Factory offsets from KodeOS v0.1.6 flash.sh. Leave the gaps erased.
image = bytearray(b'\xff') * 0x1a00000
with ZipFile("factory.zip") as archive:
    for offset, name in [(0x2000, "bootloader"), (0x8000, "partition-table"),
                         (0x1b000, "ota_data_initial"), (0x20000, "kodeos"),
                         (0xc40000, "apps"), (0x1800000, "storage")]:
        data = archive.read(f"kodeos-factory-v0.1.6/{name}.bin")
        image[offset:offset + len(data)] = data
Path("merged-binary.bin").write_bytes(image)
PY
printf '%s  merged-binary.bin\n' 6403caa39cc71b55cc3edcaa8a476de9e66df7c69781ea01fc5b7468a2f8e29f | sha256sum --check
