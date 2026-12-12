---
id: wasi
title: Building for WASI
---

# Building for WASI

Hermes builds for WASI 0.3 (`wasm32-wasip3`) with
[wasi-sdk](https://github.com/WebAssembly/wasi-sdk) 34 or later, as a static
library to embed and as the `hermes` CLI, and runs under a WASI 0.3 host such
as [wasmtime](https://wasmtime.dev) (tested with 51.0.1). Unlike the
[Emscripten build](Emscripten.md), the result needs no JavaScript host: its
only imports are the 0.3.0 versions of `wasi:cli`, `wasi:clocks`,
`wasi:filesystem` and `wasi:random`.

WASI 0.2 (`wasm32-wasip2`) is still available: set `WASI_TARGET=p2` when
running `utils/build-wasi.sh`.

## What the build contains

The target has a single thread and no JIT, so the build is the interpreter
with:

* `HERMES_SANDBOX_WASM=ON`: the setjmp/longjmp that only shermes-compiled
  code and the JIT use are compiled out, as in the wasm2c sandbox.
* No Boost.Context fibers, no concurrent GC, no threads in llvh, and a
  `SerialExecutor` that runs tasks synchronously.
* `HERMES_UNICODE_LITE=ON`, the self-contained Unicode backend.
* C++ exceptions for the JSI layer, through the WebAssembly
  exception-handling proposal (`-fwasm-exceptions`). clang 23 still emits
  the legacy encoding by default, which wasmtime rejects, so every C++ file is
  compiled with `-mllvm -wasm-use-legacy-eh=false`.
* wasi-libc's emulation of `mmap`, signals, process clocks and `getpid`.

`lib/Support/OSCompatWasi.cpp` is the platform layer; `__wasi__` guards the
POSIX calls that wasi-libc lacks elsewhere.

Time limits: `TimeLimitMonitor` needs a thread, so an embedder implements
`test_wasm_host_timeout()` and `test_and_clear_wasm_host_timeout()` (declared
in `hermes/VM/Runtime.h`) and the interpreter polls them wherever it checks
for an async break.

## Building

Hermes compiles its internal JavaScript with `hermesc` and `shermes`, so a
host build of the two comes first:

```shell
cmake -S . -B build-host -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build-host --target hermesc shermes --parallel
```

Then, with `WASI_SDK_PATH` pointing at the wasi-sdk installation:

```shell
utils/build-wasi.sh build-host build-wasm
```

The script configures with the options above and builds `hermesvm_a` and the
`hermes` CLI. Extra arguments are passed to CMake.

## Running

```shell
echo 'print("hello", 1 + 2);' > hello.js
wasmtime run --dir=. build-wasm/bin/hermes hello.js
```

`--dir=.` grants the component access to the current directory.
