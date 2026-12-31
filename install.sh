#!/bin/sh
# Installs lazyactions from GitHub releases.
#
#   curl -fsSL https://raw.githubusercontent.com/Kratosgado/lazyactions/main/install.sh | sh
#
# LAZYACTIONS_VERSION=v0.1.0  install that release instead of the latest
# INSTALL_DIR=/usr/local/bin  install there instead of ~/.local/bin
set -eu

main() {
    repo=Kratosgado/lazyactions
    dir=${INSTALL_DIR:-$HOME/.local/bin}

    case "$(uname -s)-$(uname -m)" in
        Linux-x86_64) target=linux-x86_64 ;;
        Linux-aarch64 | Linux-arm64) target=linux-arm64 ;;
        Darwin-arm64) target=macos-arm64 ;;
        *) fail "no prebuilt binary for $(uname -s) $(uname -m)" ;;
    esac

    if [ -n "${LAZYACTIONS_VERSION:-}" ]; then
        base=https://github.com/$repo/releases/download/$LAZYACTIONS_VERSION
    else
        base=https://github.com/$repo/releases/latest/download
    fi
    archive=lazyactions-$target.tar.gz

    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    echo "Downloading $archive..."
    curl -fsSL -o "$tmp/$archive" "$base/$archive" || fail "download failed: $base/$archive"
    curl -fsSL -o "$tmp/SHA256SUMS" "$base/SHA256SUMS" || fail "download failed: $base/SHA256SUMS"

    line=$(grep " $archive\$" "$tmp/SHA256SUMS") || fail "no checksum for $archive"
    if command -v sha256sum >/dev/null; then
        (cd "$tmp" && echo "$line" | sha256sum -c - >/dev/null) || fail "checksum mismatch"
    else
        (cd "$tmp" && echo "$line" | shasum -a 256 -c - >/dev/null) || fail "checksum mismatch"
    fi

    tar -xzf "$tmp/$archive" -C "$tmp"
    mkdir -p "$dir"
    install -m 755 "$tmp/lazyactions" "$dir/lazyactions"
    echo "Installed $("$dir/lazyactions" --version) to $dir/lazyactions"

    case ":$PATH:" in
        *":$dir:"*) ;;
        *) echo "Add $dir to your PATH to run it as 'lazyactions'." ;;
    esac
    command -v gh >/dev/null || echo "lazyactions needs the GitHub CLI: https://cli.github.com"
}

fail() {
    echo "install: $*" >&2
    exit 1
}

# Everything runs from here, so a download cut short does nothing.
main "$@"
