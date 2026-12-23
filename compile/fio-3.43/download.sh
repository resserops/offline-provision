#!/usr/bin/env bash
set -e
cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" || exit 1

version=fio-3.43
tarball=packages/$version.tar.gz
pin=6f57893c7a73d9ed72e9e2b6e15f136a99c137bd6a7645fdeeb4a40b3e9da78d # 与 install.sh 内置 SHA256 同源
url=https://brick.kernel.dk/snaps/$version.tar.gz

die() {
	echo "error: $*" >&2
	exit 1
}

mkdir -p packages
if [ -f "$tarball" ] && echo "$pin  ${tarball#packages/}" | (cd packages && sha256sum -c --quiet 2>/dev/null); then
	echo "already present with valid hash: $tarball"
	exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# 断点续传 + 重试 + 低速假死侦测
curl -fSL -C - --retry 5 --retry-all-errors --speed-time 60 --speed-limit 1024 --max-time 900 -o "$tmp/fio.tar.gz" "$url"

echo "$pin  $tmp/fio.tar.gz" | sha256sum -c --quiet || die "$tarball sha256 mismatch with pin (file discarded)"
tar -tzf "$tmp/fio.tar.gz" >/dev/null || die "$tarball tar structural check failed (file discarded)" # 防截断/防 200 错误页
chmod 644 "$tmp/fio.tar.gz"
mv "$tmp/fio.tar.gz" "$tarball"
ls -l "$tarball"
