#!/bin/sh
# Synthetic data only. Never copy real pmset output into the repository.
set -eu
LC_ALL=C
export LC_ALL
cd "$(dirname "$0")/.."

report() {
    rc=0
    result=$(awk -f lib/report.awk) || rc=$?
    [ "$rc" -eq "$1" ] || { echo "unexpected status $rc" >&2; exit 1; }
    case "$result" in *SECRET*) echo 'unexpected input in output' >&2; exit 1 ;; esac
}
has() {
    case "$result" in *"$1"*) ;; *) echo "missing $1" >&2; exit 1 ;; esac
}

report 0 <<'DATA'
os 26.2
uu 4.51.0
source Now drawing from 'AC Power'
displays 2
curtain running
lid    "AppleClamshellState" = No
settings sleep 30 (sleep prevented by SECRET)
settings displaysleep 10
settings SleepDisabled 1
assertions PreventUserIdleSystemSleep 1
assertions PreventUserIdleDisplaySleep 1
assertions PreventSystemSleep 0
assertions Listed by owning process:
assertions pid 11(Amphetamine): [0x11] 01:00:00 PreventUserIdleSystemSleep named: "SECRET"
assertions pid 22(ChatGPT): [0x22] 00:01:00 NoIdleSleepAssertion named: "SECRET"
assertions pid 33(UURemoteServer): [0x33] 00:00:01 PreventUserIdleDisplaySleep named: "UURemote Disable Display Sleep"
DATA
has 'macOS 26.2  |  UU 安装版本 4.51.0'
has '供电 外接电源  |  上盖 开盖  |  系统在线显示器 2'
has '系统空闲睡眠 30 分钟  |  显示器睡眠 10 分钟'
has '防系统睡眠 无'
has 'Amphetamine 看到  |  ChatGPT 看到'
has 'UU 专用防显示器睡眠请求    看到'
has '逐块检查'
has '可选的 RemoteCurtain    运行中'
has '进程名无法确认修复版本'
has '不能把保活效果单独归给 UU'

report 0 <<'DATA'
uu 4.9.7
source Now drawing from 'Battery Power'
displays 1
curtain absent
lid "AppleClamshellState" = Yes
settings sleep 0
assertions PreventUserIdleSystemSleep 0
assertions Listed by owning process:
assertions pid 44(UURemoteServer): [0x44] 00:00:01 UserIsActive named: "Wake Up Display"
assertions pid 55(SECRET): [0x55] 00:00:01 PreventUserIdleDisplaySleep named: "UURemote Disable Display Sleep"
assertions pid 66(UURemoteServer): [0x66] 00:00:01 PreventUserIdleDisplaySleep named: "SECRET"
assertions pid 77(UURemoteServer): [0x77] 00:00:01 UserIsActive named: "UURemote Disable Display Sleep"
assertions pid 88(ChatGPT): [0x88] 00:00:01 UserIsActive named: "SECRET"
DATA
has '电池  |  上盖 合盖'
has '旧版 UU'
has '可选的 RemoteCurtain    未见进程'
has '仅插电策略此时不负责保活'
has '系统空闲睡眠 未设定时'
has '防空闲睡眠 无'
has 'Amphetamine 未见  |  ChatGPT 未见'
has 'UU 专用防显示器睡眠请求    未见'

report 0 <<'DATA'
os 12.7.1
uu 4.50
source Now drawing from 'UPS Power'
settings sleep 5
assertions PreventUserIdleSystemSleep 1
displays 0
DATA
has '供电 UPS  |  上盖 未知  |  系统在线显示器 0'
has 'Amphetamine 未知'
has '可选的 RemoteCurtain    未知'
case "$result" in *'旧版 UU'*) exit 1 ;; esac

report 0 <<'DATA'
source Now drawing from 'AC Power'
settings sleep 15
assertions PreventUserIdleSystemSleep 1
assertions PreventUserIdleDisplaySleep 0
assertions Listed by owning process:
assertions pid 33(UURemoteServer): [0x33] 00:00:01 PreventUserIdleDisplaySleep named: "UURemote Disable Display Sleep"
DATA
has '读数不一致，请重试'
case "$result" in *'UU 请求显示器保持唤醒'*) exit 1 ;; esac

report 3 <<'DATA'
source SECRET
settings sleep 123456789
settings displaysleep SECRET
assertions PreventUserIdleSystemSleep SECRET
os 26.2.SECRET
uu SECRET
displays 123456789
lid "AppleClamshellState" = SECRET
DATA
has 'macOS 未知  |  UU 安装版本 未知'
has '供电 未知  |  上盖 未知  |  系统在线显示器 未知'
has '防空闲睡眠 未知'
has '关键读数不完整'
report 3 </dev/null
has 'UU 专用防显示器睡眠请求    未知'

sh check.sh --help >/dev/null
status=0
sh check.sh --invalid >/dev/null 2>&1 || status=$?
[ "$status" = 2 ] || exit 1
if [ "$(uname -s)" != Darwin ]; then
    status=0
    sh check.sh >/dev/null 2>&1 || status=$?
    [ "$status" = 2 ] || exit 1
fi
printf '%s\n' '只读报告测试通过'
