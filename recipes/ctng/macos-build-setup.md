# macOS ct-ng build environment

Setup notes for the native macOS (Apple Silicon) ct-ng builds driven by
`ruyi-build-ctng-inner-darwin`. There is no container: everything runs
on the host, so the rig must be provisioned by hand. The reference rig
is an old macOS 12.6 install (stock bash 3.2); adjust as needed.

Everything lives on a **case-sensitive** APFS volume; ct-ng needs a
case-sensitive filesystem and the macOS boot volume is not one. The
host compiler is the system `clang`; do **not** install a GNU gcc or
binutils, only the GNU userland ct-ng's scripts expect.

## Prerequisites (Homebrew)

```sh
brew install coreutils gnu-tar gnu-sed gawk m4 make grep findutils \
    ncurses xz git bash python
```

`ncurses` is for ct-ng's own kconfig; a recent `python3` (≥ 3.8; the
rig runs 3.14) is required by ct-ng and ruyi.

## 1. Case-sensitive build volume

```sh
hdiutil create -size 50g -fs 'Case-sensitive APFS' -volname RuyiSDKBuild ./RuyiSDKBuild.dmg
hdiutil attach RuyiSDKBuild.dmg
cd /Volumes/RuyiSDKBuild
```

## 2. Shell environment

Set once per shell (also needed to build ct-ng below). `local/bin` is
where ct-ng gets installed in step 4; the gnubin dirs put the GNU
userland ahead of the BSD one, and the pkgconfig path lets ct-ng's
configure find Homebrew's keg-only ncurses.

```sh
export PATH="/Volumes/RuyiSDKBuild/local/bin:/opt/homebrew/opt/coreutils/libexec/gnubin:/opt/homebrew/opt/gawk/libexec/gnubin:/opt/homebrew/opt/m4/bin:$PATH"
export PKG_CONFIG_PATH="/opt/homebrew/opt/ncurses/lib/pkgconfig"
```

## 3. ruyi (the tool)

```sh
git clone https://github.com/ruyisdk/ruyi.git
cd ruyi
python3 -m venv .venv
. ./.venv/bin/activate
pip install -U pip wheel poetry
poetry install
cd ..
```

Keep this venv activated for the build; it provides `ruyi` on PATH.

## 4. crosstool-NG

ruyici must be cloned first; the multilib fix patch lives in it.

```sh
git clone https://github.com/ruyisdk/ruyici.git

git clone --depth 1 https://github.com/crosstool-ng/crosstool-ng.git
cd crosstool-ng
git am < /Volumes/RuyiSDKBuild/ruyici/containers/unified/builder/fix-multilib.patch
./bootstrap
./configure --prefix=/Volumes/RuyiSDKBuild/local
make -j8
make install
cd ..
```

## 5. Build

```sh
cd /Volumes/RuyiSDKBuild/ruyici
ruyi admin build-package recipes/ctng/<recipe>.star
```

The `darwin-aarch64` host must be enabled in the recipe stub (see the
"macOS builds" note in [`README.md`](./README.md)). The inner script
creates its own working directories under
`/Volumes/RuyiSDKBuild/ctng-work/`; result tarballs land in the
checkout's `out/`.
