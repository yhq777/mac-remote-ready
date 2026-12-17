#!/bin/sh
set -u
cd "$(dirname "$0")/.." || exit 1

# 只在测试子 shell 里替换系统时钟，不改真实时间或等待。
simulate() {
    jump=$1
    shift
    tick=1000
    date() { printf '%s\n' "$tick"; }
    sleep() {
        tick=$((tick + $1 + jump))
        jump=0
    }
    . ./trial.sh
}

check() {
    expected=$1
    needle=$2
    shift 2
    rc=0
    output=$(simulate "$@" 2>&1) || rc=$?
    if [ "$rc" -eq "$expected" ]; then
        case "$output" in *"$needle"*) return 0 ;; esac
    fi
    printf '预期退出码 %s 和「%s」，实际退出码 %s，输出 %s\n' "$expected" "$needle" "$rc" "$output" >&2
    exit 1
}

check 0 '用法' 0 --help
for invalid in '' 0 -1 2.2 abc 86401 999999999999999999; do
    check 2 '用法' 0 "$invalid"
done
check 2 '用法' 0 1 2
check 0 '已采样 180 秒，最长间隔 5 秒' 0
check 0 '已采样 1 秒，最长间隔 1 秒' 0 1
check 0 '已采样 8 秒，最长间隔 5 秒' 0 008
check 0 '未观察到明显断档' 2 15
check 1 '观察到明显断档。已采样 15 秒，最长间隔 8 秒' 3 15
check 1 '已采样 25 秒，最长间隔 25 秒' 20 10
check 1 '时钟可能回拨' -8 15
check 1 '已采样 86400 秒' 86395 86400
printf '%s\n' 'trial.sh 测试通过'
