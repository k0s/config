#!/bin/sh
# Download the latest emx release .deb for this machine, verify it against the
# release's checksums.txt, and install it with apt.
# https://github.com/emergingrobotics/emx
set -eu
arch=$(dpkg --print-architecture)   # amd64 or arm64
tag=$(curl -fsSLo /dev/null -w '%{url_effective}' https://github.com/emergingrobotics/emx/releases/latest | sed 's|.*/tag/||')
deb="emx_${tag#v}_linux_${arch}.deb"
base="https://github.com/emergingrobotics/emx/releases/download/$tag"
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cd "$dir"
curl -fsSL -O "$base/$deb" -O "$base/checksums.txt"
grep " $deb\$" checksums.txt | sha256sum -c -
sudo apt install -y "./$deb"
emx --version
