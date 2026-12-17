# Only print fixed labels, bounded integers and validated version strings.
function version(s) { return s ~ /^[0-9][0-9]?[0-9]?\.[0-9][0-9]?[0-9]?(\.[0-9][0-9]?[0-9]?)?$/ }
function known(s) { return length(s) ? s : "未知" }
function state(s) { return !length(s) ? "未知" : (s == 1 ? "有" : "无") }
function timer(s) { return !length(s) ? "未知" : (s == 0 ? "未设定时" : s " 分钟") }
function seen(s) { return !owners ? "未知" : (s ? "看到" : "未见") }

$1 == "os" && NF == 2 && version($2) { os = $2 }
$1 == "uu" && NF == 2 && version($2) { uu = $2 }
$0 == "source Now drawing from 'AC Power'"      { power = "外接电源" }
$0 == "source Now drawing from 'Battery Power'" { power = "电池" }
$0 == "source Now drawing from 'UPS Power'"     { power = "UPS" }
$0 == "curtain running" { curtain = "运行中" }
$0 == "curtain absent"  { curtain = "未见进程" }
$1 == "lid" && $2 == "\"AppleClamshellState\"" && $3 == "=" && $4 ~ /^(Yes|No)$/ {
    lid = $4 == "Yes" ? "合盖" : "开盖"
}
$1 == "displays" && NF == 2 && $2 ~ /^[0-9][0-9]?$/ { displays = $2 }
$1 == "settings" && $3 ~ /^[0-9]+$/ && length($3) <= 5 {
    if ($2 == "sleep") systemTimer = $3
    if ($2 == "displaysleep") displayTimer = $3
    if ($2 == "SleepDisabled" && $3 ~ /^[01]$/) disabled = $3
}
$1 == "assertions" && NF == 3 && $3 ~ /^[01]$/ { flag[$2] = $3 }
$0 ~ /^assertions +Listed by owning process:/ { owners = 1 }
$1 == "assertions" && $2 == "pid" && $4 ~ /^\[0x[0-9a-fA-F]+\]$/ {
    if ($6 ~ /^(PreventUserIdleSystemSleep|NoIdleSleepAssertion|PreventSystemSleep)$/) {
        if ($3 ~ /^[0-9]+\(Amphetamine\):$/) amp = 1
        if ($3 ~ /^[0-9]+\(ChatGPT\):$/) chat = 1
    }
    if ($3 ~ /^[0-9]+\(UURemoteServer\):$/ && $6 == "PreventUserIdleDisplaySleep" &&
        $0 ~ / named: *"UURemote Disable Display Sleep"[[:space:]]*$/) uuDisplay = 1
}
END {
    print "Mac Remote Ready · 本次只读快照"
    print "macOS " known(os) "  |  UU 安装版本 " known(uu)
    print "供电 " known(power) "  |  上盖 " known(lid) "  |  系统在线显示器 " known(displays)
    print "当前策略    系统空闲睡眠 " timer(systemTimer) "  |  显示器睡眠 " timer(displayTimer)
    print "系统标志    SleepDisabled " known(disabled)
    print "当前请求    防空闲睡眠 " state(flag["PreventUserIdleSystemSleep"]) "  |  防系统睡眠 " state(flag["PreventSystemSleep"]) "  |  防显示器睡眠 " state(flag["PreventUserIdleDisplaySleep"])
    print "系统防睡请求来源    Amphetamine " seen(amp) "  |  ChatGPT " seen(chat)
    displayMismatch = uuDisplay && flag["PreventUserIdleDisplaySleep"] == "0"
    print "UU 专用防显示器睡眠请求    " (displayMismatch ? "读数不一致，请重试" : seen(uuDisplay))
    print "可选的 RemoteCurtain    " known(curtain)
    print ""
    if (power == "电池") print "• 正在用电池。UU 的仅插电策略此时不负责保活。"
    if (power == "UPS") print "• UPS 供电时请单独验证电源切换和重连。"
    if (length(uu)) {
        split(uu, v, ".")
        if (v[1]+0 < 4 || (v[1]+0 == 4 && v[2]+0 < 50))
            print "• 检测到旧版 UU，请先核对 4.50.0 起的唤醒选项。"
    } else print "• 请在 UU 的「关于」核对版本。未读到版本不代表没有安装。"
    if (lid == "合盖" || (length(displays) && displays == 0))
        print "• 请核对外接电源、外屏、键鼠和手机画面。合盖时内屏可能离线。"
    if (displays+0 > 1) print "• 逐块检查实体屏。在线计数可能包含虚拟屏。"
    if (disabled == "1" || amp || chat)
        print "• 还存在防睡标志或请求，不能把保活效果单独归给 UU。"
    if (curtain == "运行中") print "• 请在帘子菜单检查「自动」和「UU远程」。进程名无法确认修复版本。"
    if (uuDisplay && !displayMismatch) print "• UU 请求显示器保持唤醒。请现场确认防窥效果。"
    print "请手动检查 UU 唤醒选项、正常断开和意外掉线后的锁屏，以及实际任务进度。"
    if (!length(power) || !length(flag["PreventUserIdleSystemSleep"]) || !length(systemTimer)) {
        print "关键读数不完整，请在 Mac 本机复核电源设置。"
        exit 3
    }
}
