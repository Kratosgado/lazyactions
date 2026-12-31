#!/bin/sh
# Installs the Blood compiler this project pins, for CI. Checksums are from the release's
# SHA256SUMS.txt; update them together with `toolchain` in package.blood.
set -eu
version=0.0.29
case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) target=linux-x86_64 sum=9b79537d6096747979ea1d63d92a14aacd4a041ab8e1b4c6e8e74329ab421083 ;;
    Linux-aarch64) target=linux-arm64 sum=7d89c373b932ae318c022644e7101fa9a2cd792ff293e76012c19abcc5b51025 ;;
    Darwin-arm64) target=macos-arm64 sum=f9d08c66232ecf20ac9b57653e9556fd1f21e956e72cae2ba7cf829e303e7e86 ;;
    *) echo "no Blood compiler for $(uname -s) $(uname -m)" >&2; exit 1 ;;
esac
dir=${1:?usage: install-blood.sh DIR}
mkdir -p "$dir"
curl -fsSL -o "$dir/blood.tar.gz" \
    "https://github.com/anomalyco/blood/releases/download/v$version/blood-$version-$target.tar.gz"
if command -v sha256sum >/dev/null; then
    echo "$sum  $dir/blood.tar.gz" | sha256sum -c -
else
    echo "$sum  $dir/blood.tar.gz" | shasum -a 256 -c -
fi
tar -xzf "$dir/blood.tar.gz" -C "$dir"
rm "$dir/blood.tar.gz"
