#!/bin/bash
# Copyright (c) Meta Platforms, Inc. and affiliates.
#
# This source code is licensed under the MIT license found in the
# LICENSE file in the root directory of this source tree.

# Build the Hermes VM and the hermes CLI for WASI 0.3 (wasm32-wasip3) with
# wasi-sdk. Set WASI_TARGET=p2 to build for WASI 0.2 (wasm32-wasip2)
# instead. See doc/WASI.md.
#
# Usage: utils/build-wasi.sh <host-build-dir> <wasm-build-dir> [cmake args...]
#
# <host-build-dir> must contain hermesc and shermes built for the host
# (cmake --build <host-build-dir> --target hermesc shermes). WASI_SDK_PATH
# must point at wasi-sdk 34 or later.

set -eu

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <host-build-dir> <wasm-build-dir> [cmake args...]" >&2
  exit 1
fi
host_build=$(cd "$1" && pwd)
wasm_build=$2
shift 2

if [[ -z "${WASI_SDK_PATH:-}" ]]; then
  echo "Error: WASI_SDK_PATH is not set." >&2
  exit 1
fi
if [[ ! -f "$host_build/ImportHostCompilers.cmake" ]]; then
  echo "Error: '$host_build' has no ImportHostCompilers.cmake; build hermesc and shermes there first." >&2
  exit 1
fi

wasi_target=${WASI_TARGET:-p3}
case "$wasi_target" in
  p2|p3) ;;
  *)
    echo "Error: WASI_TARGET must be p2 or p3, not '$wasi_target'." >&2
    exit 1
    ;;
esac

source_dir=$(cd "$(dirname "$0")/.." && pwd)

# wasi-libc keeps mmap, signals, process clocks and getpid behind these
# macros, each backed by a library of the same name.
emulated="-D_WASI_EMULATED_MMAN -D_WASI_EMULATED_SIGNAL -D_WASI_EMULATED_PROCESS_CLOCKS -D_WASI_EMULATED_GETPID"
emulated_libs="-lwasi-emulated-mman -lwasi-emulated-signal -lwasi-emulated-process-clocks -lwasi-emulated-getpid"
# The JSI layer uses C++ exceptions, which WebAssembly provides through the
# exception-handling proposal. clang still defaults to the legacy encoding,
# which wasmtime rejects, so select the standard one. The option is only
# accepted together with -fwasm-exceptions, so it is a C++ flag.
eh="-fwasm-exceptions -mllvm -wasm-use-legacy-eh=false"

cmake -G Ninja -S "$source_dir" -B "$wasm_build" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_TOOLCHAIN_FILE="$WASI_SDK_PATH/share/cmake/wasi-sdk-$wasi_target.cmake" \
  -DIMPORT_HOST_COMPILERS="$host_build/ImportHostCompilers.cmake" \
  -DHERMES_SANDBOX_WASM=ON \
  -DHERMESVM_ALLOW_JIT=0 \
  -DHERMES_ALLOW_BOOST_CONTEXT=0 \
  -DHERMESVM_ALLOW_CONCURRENT_GC=OFF \
  -DLLVM_ENABLE_THREADS=OFF \
  -DHERMESVM_ALLOW_CONTIGUOUS_HEAP=OFF \
  -DHERMESVM_ALLOW_INLINE_ASM=OFF \
  -DHERMESVM_INDIRECT_THREADING=OFF \
  -DHERMES_CHECK_NATIVE_STACK=OFF \
  -DHERMES_UNICODE_LITE=ON \
  -DHERMES_ENABLE_INTL=OFF \
  -DHERMES_ENABLE_TEST_SUITE=OFF \
  -DHERMES_ENABLE_NAPI=OFF \
  -DHERMES_ENABLE_EH_RTTI=ON \
  -DHERMESVM_EXCEPTION_ON_OOM=ON \
  -DCMAKE_C_FLAGS="$emulated" \
  -DCMAKE_CXX_FLAGS="$emulated $eh" \
  -DCMAKE_EXE_LINKER_FLAGS="-fwasm-exceptions -lunwind $emulated_libs -Wl,-z,stack-size=8388608" \
  "$@"

cmake --build "$wasm_build" --target hermesvm_a hermes --parallel
