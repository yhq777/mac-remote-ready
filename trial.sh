#!/bin/sh
# 仅观察本进程两次采样的间隔，不申请保持唤醒。
PATH=/bin:/usr/bin
LC_ALL=C
export PATH LC_ALL

usage() {
    printf '%s\n' '用法为 sh trial.sh [秒数]，可填 1 到 86400 的整数，默认 180' \
        '每次等待最多 5 秒，实际间隔比预期多出至少 3 秒会提示。Ctrl+C 可停止。'
}

if [ "$#" -eq 1 ] && [ "$1" = --help ]; then usage; exit 0; fi
duration=${1-180}
duration=${duration#"${duration%%[!0]*}"}  # 去掉前导零，避免算术表达式按八进制解释。
case $duration in
    ''|*[!0-9]*|??????*) usage >&2; exit 2 ;;
esac
if [ "$#" -gt 1 ] || [ "$duration" -gt 86400 ]; then usage >&2; exit 2; fi

trap 'printf "\n测试已停止。\n" >&2; exit 130' INT
printf '开始 %s 秒测试。可锁屏或断开远控，请保留终端会话。\n' "$duration"
start=$(date -u +%s) || exit 3
previous=$start
end=$((start + duration))
longest=0
status=0
result='未观察到明显断档'
while [ "$previous" -lt "$end" ]; do
    wait_for=$((end - previous))
    if [ "$wait_for" -gt 5 ]; then wait_for=5; fi
    sleep "$wait_for" || exit 3
    now=$(date -u +%s) || exit 3
    gap=$((now - previous))
    if [ "$gap" -lt "$wait_for" ]; then
        result='时钟可能回拨，已提前停止'
        status=1
        break
    fi
    if [ "$gap" -gt "$longest" ]; then longest=$gap; fi
    if [ "$gap" -gt "$((wait_for + 2))" ]; then
        result='观察到明显断档'
        status=1
    fi
    previous=$now
done
printf '%s。已采样 %s 秒，最长间隔 %s 秒。\n' "$result" "$((previous - start))" "$longest"
printf '%s\n' '时钟跳变和进程调度会影响结果。此测试不能证明系统一直醒着或实际任务成功。'
exit "$status"
