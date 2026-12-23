#!/usr/bin/env bash
# usage: enable.sh [-h] [-s] [{on,off}]
#
# enable or disable the fio-3.43 commands
#
# positional arguments:
#   {on,off}      on: enable the commands; off: disable them (default: on)
#
# options:
#   -h, --help    show this help message and exit
#   -s, --system  enable system-wide (requires root)
set -e

script_path=$(readlink -f "${BASH_SOURCE[0]}")
script_dir=$(dirname "$script_path")
version=fio-3.43

die() {
	echo "error: $*" >&2
	exit 1
}

# 解析入参
action='' system=0
while [ $# -gt 0 ]; do
	case $1 in
	on | off)
		[ -z "$action" ] || die "more than 1 positional arguments"
		action=$1
		shift
		;;
	-s | --system)
		system=1
		shift
		;;
	-h | --help)
		sed -n '2,11p' "$script_path" | cut -c3-
		exit 0
		;;
	*) die "unrecognized arguments: $1" ;;
	esac
done
[ -n "$action" ] || action=on

# 设置软链接目标
ln_dir="$HOME/.local/bin"
if [ "$system" = 1 ]; then
	[ "$(id -u)" -eq 0 ] || die "root privileges are required for system-wide installation"
	ln_dir=/usr/local/bin
fi

# 收集软链接映射
declare -A ln2exe=()
for exe in "$script_dir"/bin/*; do
	if [ -f "$exe" ] && [ -x "$exe" ]; then
		ln2exe["$ln_dir/${exe##*/}"]="$exe" # ${exe##*/} 等价 $(basename "$exe")
	fi
done
[ "${#ln2exe[@]}" -gt 0 ] || die "no executable found in '$script_dir/bin'"

# 创建软链接
on() {
	mkdir -p "$ln_dir" 2>/dev/null || die "failed to create directory '$ln_dir'"
	ln -sfn -t "$ln_dir" "${ln2exe[@]}"
	echo "enabled $version to '$ln_dir'"
}

# 撤回软链接
off() {
	local ln exe removed=0
	for ln in "${!ln2exe[@]}"; do
		exe=${ln2exe["$ln"]}
		if [ -L "$ln" ] && [ "$(readlink -f "$ln")" = "$(readlink -f "$exe")" ]; then
			rm -f "$ln"
			removed=$((removed + 1))
		fi
	done
	if [ "$removed" -gt 0 ]; then
		echo "disabled $version from '$ln_dir'"
	else
		echo "nothing to disable for $version"
	fi
}

"$action"
