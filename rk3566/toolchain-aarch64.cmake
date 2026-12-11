# Cross-build fpvDROID's desktop tools (kp_sim, kp_gen, kp_live) for an
# aarch64 Linux board (Radxa ZERO 3W, RK3566, Debian bookworm). See README.md.
#   cmake -S native -B build/rk3566 -DCMAKE_TOOLCHAIN_FILE=$PWD/rk3566/toolchain-aarch64.cmake \
#         -DRK_SYSROOT=/path/to/board/sysroot -DRK_LIBUSB=/path/to/libusb-arm64-install
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR aarch64)
set(RK_CROSS "aarch64-linux-gnu-" CACHE STRING "compiler prefix")
set(CMAKE_C_COMPILER ${RK_CROSS}gcc)
set(CMAKE_CXX_COMPILER ${RK_CROSS}g++)
if(RK_SYSROOT)
  set(CMAKE_SYSROOT ${RK_SYSROOT})
  set(SYSINC "-isystem ${RK_SYSROOT}/usr/include/aarch64-linux-gnu -B${RK_SYSROOT}/usr/lib/aarch64-linux-gnu")
  set(SYSLIB "-L${RK_SYSROOT}/usr/lib/aarch64-linux-gnu -L${RK_SYSROOT}/lib/aarch64-linux-gnu")
endif()
if(RK_LIBUSB)
  set(USBINC "-I${RK_LIBUSB}/include")
  set(USBLIB "-L${RK_LIBUSB}/lib")
  # devourer finds libusb with pkg-config: only this one, not the PC's
  set(ENV{PKG_CONFIG_LIBDIR} "${RK_LIBUSB}/lib/pkgconfig")
  set(ENV{PKG_CONFIG_SYSROOT_DIR} "")
endif()
set(FLAGS "${SYSINC} ${USBINC} -mcpu=cortex-a55")
set(CMAKE_C_FLAGS_INIT "${FLAGS}")
set(CMAKE_CXX_FLAGS_INIT "${FLAGS}")
# static libstdc++ so the binary runs on the board's older one; the shim covers
# glibc 2.38's __isoc23_strto* names when the compiler is newer than the board
set(CMAKE_EXE_LINKER_FLAGS_INIT "${SYSLIB} ${USBLIB} -static-libstdc++ -static-libgcc ${CMAKE_CURRENT_LIST_DIR}/isoc23-shim.c")
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
