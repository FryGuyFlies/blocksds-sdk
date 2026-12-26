# BlocksDS SDK

This is an SDK for Nintendo DS.

Please, check the documentation [here](https://blocksds.skylyrac.net/).

## macOS High Sierra (10.13) Setup

This fork adds support for building BlocksDS on macOS High Sierra using MacPorts (`arm-none-eabi-gcc`, `arm-none-eabi-binutils`, `meson`, `ninja`, `python310`) and a precompiled `picolibc` library.

### Prerequisites

1. Install **Xcode Command Line Tools** (`xcode-select --install`).
2. Install **MacPorts** for macOS 10.13 High Sierra.

### Installation

    git clone --recurse-submodules -b macos-high-sierra https://github.com/FryGuyFlies/blocksds-sdk.git
    cd blocksds-sdk
    ./scripts/setup_macos_high_sierra.sh

After setup finishes, export the environment variables printed by the script (or add them to `~/.bash_profile` / `~/.zshrc`):

    export BLOCKSDS=/path/to/blocksds-sdk
    export BLOCKSDSEXT=/path/to/blocksds-sdk/external
    export WONDERFUL_TOOLCHAIN=/opt/local
