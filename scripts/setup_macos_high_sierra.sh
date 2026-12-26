#!/usr/bin/env bash
# SPDX-License-Identifier: CC0-1.0
# Setup script to build and install BlocksDS on macOS High Sierra (10.13) using MacPorts.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SDK_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

WONDERFUL_DIR="/opt/wonderful/toolchain/gcc-arm-none-eabi"
BLOCKSDS_DIR="/opt/blocksds"
PICOLIBC_BUILD_DIR="/tmp/picolibc-blocksds-build"

echo "==> 1. Installing required MacPorts packages..."
sudo port -N install \
  gcc15 \
  arm-none-eabi-binutils \
  arm-none-eabi-gcc \
  meson \
  ninja \
  libpng \
  zlib \
  cmake \
  git

GCC_SPECS_DIR="$(dirname "$(/opt/local/bin/arm-none-eabi-gcc -print-libgcc-file-name)")"
echo "    Detected ARM GCC specs directory: $GCC_SPECS_DIR"

echo "==> 2. Building and installing picolibc for arm-none-eabi..."
sudo mkdir -p "$WONDERFUL_DIR/bin" "$WONDERFUL_DIR/arm-none-eabi"
rm -rf "$PICOLIBC_BUILD_DIR"
git clone --depth 1 https://github.com/picolibc/picolibc.git "$PICOLIBC_BUILD_DIR/src"

cat << 'CROSS_EOF' > "$PICOLIBC_BUILD_DIR/cross-arm-none-eabi.txt"
[binaries]
c = '/opt/local/bin/arm-none-eabi-gcc'
ar = '/opt/local/bin/arm-none-eabi-ar'
as = '/opt/local/bin/arm-none-eabi-as'
ld = '/opt/local/bin/arm-none-eabi-ld'
strip = '/opt/local/bin/arm-none-eabi-strip'

[host_machine]
system = 'none'
cpu_family = 'arm'
cpu = 'arm'
endian = 'little'

[properties]
skip_sanity_check = true
CROSS_EOF

meson setup "$PICOLIBC_BUILD_DIR/build" "$PICOLIBC_BUILD_DIR/src" \
  --cross-file "$PICOLIBC_BUILD_DIR/cross-arm-none-eabi.txt" \
  --prefix="$WONDERFUL_DIR/arm-none-eabi" \
  -Dmultilib=true \
  -Dspecsdir="$GCC_SPECS_DIR" \
  -Dtests=false

ninja -C "$PICOLIBC_BUILD_DIR/build"
sudo ninja -C "$PICOLIBC_BUILD_DIR/build" install

# Prevent picolibc.specs from injecting picolibc.ld over BlocksDS linker scripts
sudo sed -E -i '' 's/%\{!T[^}]*picolibc\.ld\}//g' "$GCC_SPECS_DIR/picolibc.specs"

echo "==> 3. Creating Wonderful Toolchain wrapper scripts..."
sudo rm -f "$WONDERFUL_DIR/bin/arm-none-eabi-"*
for src in /opt/local/bin/arm-none-eabi-*; do
  name="$(basename "$src")"
  dst="$WONDERFUL_DIR/bin/$name"
  case "$name" in
    *gcc*|*g++*|*c++*|*cpp*)
      sudo tee "$dst" > /dev/null << WRAP_EOF
#!/bin/sh
case "\$*" in
  *-specs=*) exec /opt/local/bin/$name "\$@" ;;
  *) exec /opt/local/bin/$name -specs=picolibc.specs "\$@" ;;
esac
WRAP_EOF
      ;;
    *)
      sudo tee "$dst" > /dev/null << WRAP_EOF
#!/bin/sh
exec /opt/local/bin/$name "\$@"
WRAP_EOF
      ;;
  esac
  sudo chmod +x "$dst"
done

echo "==> 4. Building and installing BlocksDS SDK..."
cd "$SDK_ROOT"
BLOCKSDS="$SDK_ROOT" make HOSTCC=gcc-mp-15 HOSTCXX=g++-mp-15 -j"$(sysctl -n hw.ncpu)"

sudo mkdir -p "$BLOCKSDS_DIR/external"
sudo chown -R "$USER":staff "$BLOCKSDS_DIR"
BLOCKSDS="$SDK_ROOT" make install

echo "==> 5. Configuring ~/.bash_profile..."
PROFILE="$HOME/.bash_profile"
touch "$PROFILE"
grep -q 'export BLOCKSDS=' "$PROFILE" || echo 'export BLOCKSDS=/opt/blocksds/core' >> "$PROFILE"
grep -q 'export BLOCKSDSEXT=' "$PROFILE" || echo 'export BLOCKSDSEXT=/opt/blocksds/external' >> "$PROFILE"
grep -q '/opt/blocksds/core/tools/ndstool' "$PROFILE" || \
  echo 'export PATH="/opt/blocksds/core/tools/grit:/opt/blocksds/core/tools/mmutil:/opt/blocksds/core/tools/ndstool:$PATH"' >> "$PROFILE"

echo "Done! Run 'source ~/.bash_profile' to load BlocksDS environment variables."
