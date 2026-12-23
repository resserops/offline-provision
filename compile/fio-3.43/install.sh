#!/usr/bin/env bash
# usage: install.sh [-h] [-s]
#
# compile and install fio-3.43 to <opt>/fio-3.43
#
# options:
#   -h, --help    show this help message and exit
#   -s, --system  install system-wide (requires root)
set -e

script_path=$(readlink -f "${BASH_SOURCE[0]}")
script_dir=$(dirname "$script_path")

version=fio-3.43
tar=$script_dir/packages/$version.tar.gz
tar_sha256=6f57893c7a73d9ed72e9e2b6e15f136a99c137bd6a7645fdeeb4a40b3e9da78d

die() {
	echo "error: $*" >&2
	exit 1
}

# 解析入参
system=0
while [ $# -gt 0 ]; do
	case $1 in
	-s | --system)
		system=1
		shift
		;;
	-h | --help)
		sed -n '2,8p' "$script_path" | cut -c3-
		exit 0
		;;
	*) die "unrecognized arguments: $1" ;;
	esac
done

# Hash 和依赖校验
echo "$tar_sha256  $tar" | sha256sum -c --quiet || die "$version.tar.gz sha256 mismatch"
command -v gcc >/dev/null || die "command gcc not found in PATH"
command -v make >/dev/null || die "command make not found in PATH"

# 创建 opt 目录
opt_dir="$HOME/.local/opt"
if [ "$system" = 1 ]; then
	[ "$(id -u)" -eq 0 ] || die "root privileges are required for system-wide installation"
	opt_dir=/opt
fi

mkdir -p "$opt_dir" 2>/dev/null || die "failed to create directory '$opt_dir'"
opt_dir=$(readlink -f "$opt_dir")
ver_dir=$opt_dir/$version

# 创建临时构建目录
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT

# 解压
tar -xf "$tar" -C "$temp_dir" --strip-components=1

# 构建并安装
cd "$temp_dir"
./configure --prefix="$ver_dir"
make -j"$(nproc)"
make install

# 使能
install -m 755 "$script_dir/enable.sh" "$ver_dir/enable.sh"
if [ "$system" = 1 ]; then
	"$ver_dir/enable.sh" on --system
else
	"$ver_dir/enable.sh" on
fi

echo "installed $version to '$ver_dir'"
