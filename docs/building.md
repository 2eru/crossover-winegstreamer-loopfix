# Building from source

The DLL is CrossOver 26.3's own `winegstreamer.dll`, rebuilt with one patch. Building it yourself lets you check that the released binary contains nothing else.

## 1. Get the source

CodeWeavers publishes the sources it is required to under the LGPL at <https://www.codeweavers.com/crossover/source>. Download the Wine source for **CrossOver 26.3**.

## 2. Build (Linux, e.g. Ubuntu 24.04)

```
sudo apt install gcc-mingw-w64-x86-64 flex bison \
    libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev
bash scripts/build.sh /path/to/crossover-26.3-wine-source.tar.xz
```

The script extracts the source into `build/`, applies the patch, configures a minimal x86_64 PE build, builds only `winegstreamer.dll`, strips debug info into `dist/` and prints the SHA-256. It takes about a minute.

## 3. Compare with the release

Builds are not bit-for-bit reproducible: the linker writes a timestamp into the PE header, so the file hash differs. The code is identical; compare the disassembly instead:

```
x86_64-w64-mingw32-objdump -d dist/winegstreamer.dll        | tail -n +4 | md5sum
x86_64-w64-mingw32-objdump -d released/winegstreamer.dll    | tail -n +4 | md5sum
cmp -l dist/winegstreamer.dll released/winegstreamer.dll   # 5 bytes: PE timestamp + checksum
```
