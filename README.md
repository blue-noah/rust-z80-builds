# rust-z80-builds

Unofficial builds of [rust-z80](https://github.com/llvm-z80/rust-z80), the fork of the Rust compiler for the Zilog Z80, which has no binary releases. The sources are built as they are, at a pinned commit, for Linux x86-64 and for Macs with Apple silicon. Why it exists and how to use it, step by step: [blue-noah.github.io/rust-z80-builds](https://blue-noah.github.io/rust-z80-builds/).

This repository is not affiliated with the rust-z80, llvm-z80, Rust or LLVM projects.

## What a release has

One archive for each system, and `SHA256SUMS`. In the archive's folder:

| Path | What it is |
|---|---|
| `bin/rustc`, `lib/` | the stage 1 compiler, with the libraries for the host and `core` and `alloc` for `z80-unknown-none-elf` |
| `bin/elf2rel` | converts LLVM's objects to those of SDCC's linker; from the same sources |
| `bin/llvm-ar`, `lib/z80/z80_rt.lib` | the archiver and the arithmetic that the compiler calls, both from a release of [llvm-z80](https://github.com/llvm-z80/llvm-z80/releases), checked by its SHA-256 |
| `commit` | the commit of rust-z80 |
| `licenses/` | the licenses of rust-z80 and llvm-z80 |

There is no Cargo: use your own, with `RUSTC=<folder>/bin/rustc`. To link you also need [SDCC](https://sdcc.sourceforge.net/).

llvm-z80 is young and has open miscompilations: test what you build.

## How to make a release

1. In a pull request, change the versions at the top of `build.sh` and in `docs/index.html`. CI builds both archives and compiles a small program for the Z80 with each.
2. After the merge, push a tag on `main`: the first seven digits of the commit and a revision, as in `09f8570-r1`. CI builds again and publishes the release.

To build on your own computer: `./build.sh <folder>`. It needs zsh, a C++ compiler, CMake, Ninja, Python 3 and Cargo.

## License

The files of this repository are under the [MIT license](LICENSE). The compiler in the releases is not: rust-z80 is under the MIT license and the Apache License 2.0, with parts under other licenses, and llvm-z80 is under the Apache License 2.0 with LLVM exceptions. Their texts are in each archive.
