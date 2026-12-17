#!/bin/sh
# Read-only snapshot. Raw command output is passed only to the local parser.
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin
LC_ALL=C
export PATH LC_ALL

case "$#:${1-}" in
    0:) ;;
    1:--help|1:-h) printf '%s\n' '在 Mac 上运行 sh check.sh 查看当前电源、屏幕和唤醒请求。只读，无需管理员权限。'; exit 0 ;;
    *) printf '%s\n' '用法为 sh check.sh 或 sh check.sh --help' >&2; exit 2 ;;
esac
if [ "$(uname -s)" != Darwin ]; then
    printf '%s\n' '自检需要 macOS。其他系统可以阅读指南或运行离线测试。' >&2
    exit 2
fi
base=$(CDPATH='' cd -P "$(dirname "$0")" && pwd)

# Prefix every line, including unexpected app-provided names. Drop failed probes.
probe() {
    tag=$1
    shift
    if value=$("$@" 2>/dev/null); then
        printf '%s\n' "$value" | sed "s/^/$tag /"
    fi
}

{
    probe os sw_vers -productVersion
    probe source pmset -g batt
    probe settings pmset -g
    probe assertions pmset -g assertions
    # Check the current user only. Discard all PIDs, even on errors.
    if uid=$(id -u 2>/dev/null); then
        if pgrep -x -u "$uid" RemoteCurtain >/dev/null 2>&1; then
            echo 'curtain running'
        elif [ "$?" -eq 1 ]; then
            echo 'curtain absent'
        fi
    fi
    probe lid ioreg -r -n IOPMrootDomain -d 1
    # Only the online count, no display IDs. No Apple Events to other apps.
    probe displays osascript -l JavaScript -e '
        ObjC.import("CoreGraphics")
        var n = Ref()
        if ($.CGGetOnlineDisplayList(0, null, n) !== 0) throw Error()
        String(n[0])'
    for app in /Applications/UURemote.app "${HOME:-/nonexistent}/Applications/UURemote.app"; do
        if [ -f "$app/Contents/Info.plist" ]; then
            probe uu /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist"
            break
        fi
    done
} | awk -f "$base/lib/report.awk"
