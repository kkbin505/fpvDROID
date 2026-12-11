# fpvDROID's analog receiver on an RK3566 (Radxa ZERO 3W): benchmark

Question: can a Radxa ZERO 3W (RK3566, 4× Cortex-A55 1.8 GHz, Debian bookworm)
run fpvDROID's analog receiver in real time, with an RTL8812BU as the SDR?

The desktop tools here run fpvDROID's real radio code without an Android phone:
- `kp_sim` runs the radio on a recording instead of the adapter.
- `kp_live` uses an adapter plugged in over USB 3.
- `kp_gen` makes a synthetic recording.

## Quick start (prebuilt binaries)

`bin/` holds aarch64 builds of `b31d68b` (v0.1.1):
- statically linked libstdc++ and libusb;
- needs glibc 2.36 or newer (Debian bookworm);
- `-mcpu=cortex-a55`.

On the board:

```sh
git clone -b rk3566-bench https://github.com/kkbin505/fpvDROID.git
cd fpvDROID/rk3566
sh bench.sh                 # about 2 minutes; writes 160 MB to /tmp/fpvdroid-bench
```

Set `TMPDIR=/somewhere` if /tmp is small. Use `sh bench.sh BIN_DIR SECONDS` to choose other binaries or a longer run.

`bench.sh` plays 1 s of synthetic NTSC (5769 MHz, CNR 20 dB) in a loop. It runs four cases, about 20 s each:

| case | options |
|---|---|
| 40msps | default |
| 40msps-comb-smooth | `--comb --smooth` |
| 20msps | `--msps 20` |
| 20msps-comb-smooth | `--msps 20 --comb --smooth` |

For each case it prints the averages after the first 5 s.

### Reading the numbers
- **`dsp_load`** is the front-end thread (mixing, filters, decimation). **`decode_load`** is the video decoder thread. Each is the share of real time the thread is busy: **at or above about 0.9, it can't keep up.**
- **`dropped` / `decode_dropped` / `late_busy`** count lost work. They should stay 0.
- **`lock`** close to 1 means the picture is locked.

Reference, i5-5250U PC (Broadwell 2C/4T, `build/host`):

```
40msps                 dsp_load 0.18  decode_load 0.11  fps 14.7/59.94  dropped 0  decode_dropped 0  late_busy 0  lock 0.96
40msps-comb-smooth     dsp_load 0.18  decode_load 0.16  fps 14.0/59.94  dropped 0  decode_dropped 0  late_busy 0  lock 0.96
20msps                 dsp_load 0.14  decode_load 0.18  fps 25.0/59.94  dropped 0  decode_dropped 0  late_busy 0  lock 0.97
20msps-comb-smooth     dsp_load 0.14  decode_load 0.28  fps 25.0/59.94  dropped 0  decode_dropped 0  late_busy 0  lock 0.96
```

`fps` here is the rate of pictures handed out with no viewer attached, not the decoder's limit. Compare the loads between machines, not fps.

## Live with an adapter (RTL8812BU on USB 3)

```sh
sudo ./bin/kp_live --watch 5769 --frames | \
  ffplay -f rawvideo -pixel_format rgb0 -video_size 720x484 -framerate 60 -fflags nobuffer -i -
```

Add `--msps 20` and/or `--comb --smooth` as above. The status JSON goes to stderr once a second.

## Building it yourself

**On a Debian/Ubuntu PC, for the PC:**

```sh
sudo apt install cmake g++ pkg-config libusb-1.0-0-dev binutils-mipsel-linux-gnu xxd
git submodule update --init --recursive
cmake -S native -B build/host -DCMAKE_BUILD_TYPE=Release
make -C build/host -j"$(nproc)" kp_sim kp_gen kp_live
```

The MIPS binutils and xxd build the adapter firmware in wifi-sdr.

**Cross-build for the board:**
1. Install an aarch64 compiler: `crossbuild-essential-arm64`, or any `aarch64-*-gcc`.
2. Get libusb for arm64. Easiest is to build it static from `third_party/libusb`:

   ```sh
   ./configure --host=aarch64-linux-gnu --disable-shared --disable-udev --prefix=$HOME/usb-arm64
   make install
   ```
3. Optionally, use a copy of the board's root filesystem as the sysroot, so the binary links against the board's glibc.
4. Configure and build:

   ```sh
   cmake -S native -B build/rk3566 -DCMAKE_BUILD_TYPE=Release \
     -DCMAKE_TOOLCHAIN_FILE=$PWD/rk3566/toolchain-aarch64.cmake \
     -DRK_CROSS=aarch64-linux-gnu- -DRK_LIBUSB=$HOME/usb-arm64 [-DRK_SYSROOT=/path/to/sysroot]
   make -C build/rk3566 -j"$(nproc)" kp_sim kp_gen kp_live
   ```

`isoc23-shim.c` is needed when the compiler's glibc is 2.38 or newer and the board's is older. GCC 14's static libstdc++ calls `__isoc23_strto*`, which the shim maps to the old names.

## Native build on the board

The same as the PC build, on the board itself. It takes a while on four A55 cores.
