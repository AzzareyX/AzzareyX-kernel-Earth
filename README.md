# AzzareyX Kernel Earth

*A kernel built and compiled with GitHub Actions.*

A custom Linux 4.19 kernel for the Xiaomi Redmi 12C (codename: **earth**), based on LineageOS 23.2 and modified with the latest Linux CIP, SUSFS 2.4.0 inline hooks, FinaSU as root and manager, and NoMount support. More features will be added in the future.

## Features

- Based on LineageOS 23.2 kernel source
- Merged with the latest Linux CIP (v4.19.325-cip137 + ST v4.19-st21)
- SUSFS v2.4.0 with inline hooks (backported)
- FinaSU v2.0.2 as root solution and manager
- NoMount v2.3.1 built into the kernel
- Flashable AnyKernel3 zip

## Installation

> **Note:** Only works for the **earth** codename, on AOSP- or LineageOS-based custom ROMs.

1. **Back up your boot partition** with recovery first, just in case you get a bootloop or the device refuses to boot.
2. Download the latest release.
3. Flash it with recovery, then install the FinaSU manager APK.

## DWYOR

**DWYOR (Do With Your Own Risk).** There is no obligation to try this kernel. Everything is up to the user, and we as developers will not be responsible for any damage to your device.

## Credits

- **Created by:** [AzzareyX](https://github.com/AzzareyX) and [OpenCode AI](https://opencode.ai)
- **Kernel source:** [LineageOS](https://lineageos.org) ([android_kernel_xiaomi_earth](https://github.com/LineageOS/android_kernel_xiaomi_earth)) and [Xiaomi](https://www.mi.com)
- **CIP patches:** [CIP Kernel Project](https://cip-project.org) ([linux-cip](https://gitlab.com/cip-project/cip-kernel/linux-cip))
- **FinaSU:** [LyraVoid/FinaSU](https://github.com/LyraVoid/FinaSU)
- **KernelSU:** [tiann/KernelSU](https://github.com/tiann/KernelSU)
- **SUSFS:** [simonpunk/susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu)
- **SUSFS v2.4.0 backport:** [JackA1ltman/NonGKI_Kernel_Build_2nd](https://github.com/JackA1ltman/NonGKI_Kernel_Build_2nd)
- **NoMount:** [maxsteeel/nomount](https://github.com/maxsteeel/nomount)
- **AnyKernel3:** [osm0sis/AnyKernel3](https://github.com/osm0sis/AnyKernel3)
- **Toolchain:** [LLVM/Clang](https://llvm.org)
- **CI:** [GitHub Actions](https://github.com/features/actions)
