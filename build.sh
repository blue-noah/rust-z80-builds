#!/bin/zsh
# Builds rust-z80 at a pinned commit, stage 1 for the Z80, and packs it with what it needs.
#
#   ./build.sh <folder>
#
# The sources and the build stay in <folder>/build; the archive is <folder>/rust-z80-<commit>-<host>.tar.xz.
set -eu

commit=09f85704203cf15f2cd1da7f033a2ce1eb540d0d
release_tag=llvmz80-23.1.7-r1
case $(uname -sm) in
    "Darwin arm64")
        host=aarch64-apple-darwin
        host_backend=AArch64
        release=LLVM-Z80-23.1.7-r1-macOS-ARM64
        release_sha256=b9ea31b927aec9759b66998f3b25eb1a041c730b2b4706464e848f17fad36b5e
        ;;
    "Linux x86_64")
        host=x86_64-unknown-linux-gnu
        host_backend=X86
        release=LLVM-Z80-23.1.7-r1-Linux-X64
        release_sha256=a98582dcbcca0043806b2d96683d1455d6b7d6dc26623a14d67a6ee4dac9a4a2
        ;;
    *)
        print -u2 "build.sh: only for a Mac with Apple silicon or Linux x86-64"
        exit 1
        ;;
esac

folder=${1:?usage: build.sh <folder>}
folder=${folder:A}
name=rust-z80-${commit[1,7]}-$host
build=$folder/build
source=$build/rust-z80
out=$build/$name
rm -rf $out
mkdir -p $out/bin $out/lib/z80 $out/licenses/rust-z80 $out/licenses/llvm-z80

# The release of llvm-z80: only the archiver and the runtime.
archive=$build/$release.tar.xz
[[ -f $archive ]] || curl -fL --retry 3 -o $archive \
    https://github.com/llvm-z80/llvm-z80/releases/download/$release_tag/$release.tar.xz
print "$release_sha256  $archive" | shasum -a 256 -c -
tar -xJf $archive -C $build $release/bin/llvm-ar $release/lib/z80/z80_rt.lib
cp $build/$release/bin/llvm-ar $out/bin/
cp $build/$release/lib/z80/z80_rt.lib $out/lib/z80/

# The compiler.
if [[ ! -d $source/.git ]]; then
    git init -q $source
    git -C $source remote add origin https://github.com/llvm-z80/rust-z80.git
fi
git -C $source fetch -q --depth 1 origin $commit
git -C $source checkout -q $commit
cat > $source/bootstrap.toml <<TOML
change-id = "ignore"

[llvm]
download-ci-llvm = false
targets = "$host_backend"
experimental-targets = "Z80"
ninja = true
assertions = false

[rust]
deny-warnings = false
lld = false
debug = false
debuginfo-level = 0
channel = "dev"

[build]
build = "$host"
host = ["$host"]
target = ["$host", "z80-unknown-none-elf"]
extended = false
tools = []
docs = false
compiler-docs = false

[target.z80-unknown-none-elf]
optimized-compiler-builtins = false
rustflags = ["-Cllvm-args=-z80-warn-stack-align-padding=0"]
TOML
# On a CI runner Rust's build would take the settings of Rust's own CI.
(cd $source && env -u CI -u GITHUB_ACTIONS \
    ./x build --stage 1 library --target $host,z80-unknown-none-elf)
cargo build --release --manifest-path $source/src/llvm-project/z80-utils/Cargo.toml -p elf2rel \
    --target-dir $build/z80-utils
cp $build/z80-utils/release/elf2rel $out/bin/

# LLVM's own tools stay out, but for rust-objcopy, with which rustc strips the host's programs.
stage=$source/build/$host/stage1
cp $stage/bin/rustc $out/bin/
rsync -a --exclude /z80 --exclude rustlib/src --exclude rustlib/rustc-src \
    --exclude "rustlib/*/bin/llc" --exclude "rustlib/*/bin/opt" --exclude "rustlib/*/bin/llvm-*" \
    $stage/lib/ $out/lib/
cp -R $source/{COPYRIGHT,LICENSE-APACHE,LICENSE-MIT,LICENSES,license-metadata.json} $out/licenses/rust-z80/
cp $source/src/llvm-project/{LICENSE.TXT,NOTICE,AUTHORS} $out/licenses/llvm-z80/
print $commit > $out/commit

tar -C $build -cf - $name | xz -6 -T0 > $folder/$name.tar.xz
print "$folder/$name.tar.xz"
