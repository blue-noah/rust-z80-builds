#!/bin/zsh
# Unpacks an archive of build.sh into a new folder and compiles check/check.rs for the Z80 with it, up
# to the object for SDCC's linker.
#
#   ./check.sh <archive>
set -eu

archive=${1:?usage: check.sh <archive>}
here=${0:A:h}
folder=$(mktemp -d)
trap 'rm -rf $folder' EXIT
tar -xJf $archive -C $folder
z80=$folder/${${archive:t}%.tar.xz}

$z80/bin/rustc -vV
# A program for the host, as Cargo's build scripts are.
print 'fn main() { println!("the host compiles"); }' > $folder/host.rs
$z80/bin/rustc -C strip=debuginfo -o $folder/host $folder/host.rs
$folder/host

cd $folder
$z80/bin/rustc --edition 2024 --crate-name check --crate-type staticlib --target z80-unknown-none-elf \
    -C opt-level=2 -C codegen-units=1 $here/check/check.rs
$z80/bin/llvm-ar x libcheck.a
$z80/bin/elf2rel check.*.o check.rel
grep "^S _checksum Def" check.rel
[[ $($z80/bin/llvm-ar t $z80/lib/z80/z80_rt.lib | wc -l) -gt 0 ]]
print "${archive:t}: the Z80 compiles"
