# 需要现场纯黑时，怎样确认用上了修复

[返回指南](../README.md) · [只用 UU 的隐私屏保](setup.md#保护现场画面) · [卡在黑屏时的恢复](recovery.md)

**这是可选步骤。** 如果预设屏保够用，可以跳过本页。RemoteCurtain 让实体屏显示黑色，背光可能仍亮着，本地键鼠也仍然能操作。自动检测有延迟，连接开始时可能短暂露出桌面。需要始终不露出内容的场景，优先保留系统锁屏，用终端或将电脑放在可信环境。

## 先看三个地方

| 核对项 | 怎样看 | 看到什么才算通过 |
| --- | --- | --- |
| 程序在运行吗 | 在本项目目录运行 `sh check.sh`，再看菜单栏的帘子图标 | 报告有同名进程，点开菜单能响应。未见进程时先确认当前用户已登录、应用已启动 |
| 自动检测开了吗 | 点帘子图标，查看「模式」「检测」 | 选中「自动」和「UU远程」，没有「已暂停黑屏」。只用 UU 时可关掉 VNC 检测 |
| 真的有修复吗 | 核对源码提交和安装副本，方法见下方 | 安装包能追溯到含修复的源码，重新打开正确副本，实际连入能识别且手机可用 |

**上游 [v0.2.3](https://github.com/cxzl25/MacRemoteCurtain/releases/tag/v0.2.3) 曾漏判一次 UU 4.51.0 的真实连接。** 当时只有一个 UDP 套接字，旧版需要连续两次至少三个。空闲也可能只有一个，直接降低阈值会误判。

[上游 PR #1](https://github.com/cxzl25/MacRemoteCurtain/pull/1) 提出了修复。这里提供的是 [PR 的固定源码提交 8fabe8e](https://github.com/yhq777/MacRemoteCurtain/tree/8fabe8efe421a0aaeec34d92b3c1beb614220659)，**不假定上游已合并或有对应发行包**。如果不想自己编译，先用 UU 隐私屏保，等上游发布说明明确包含修复后再评估。

## 获取和验证修复版

只在可信 Mac 上操作，需要 Git 和 Xcode Command Line Tools。下面会克隆项目并编译到新目录，**不会安装、运行黑屏应用或修改系统设置**。先检查 [改动](https://github.com/cxzl25/MacRemoteCurtain/pull/1/files)和[构建脚本](https://github.com/yhq777/MacRemoteCurtain/blob/8fabe8efe421a0aaeec34d92b3c1beb614220659/scripts/build.sh)，选择一个没有同名子目录的位置开始。

```sh
git clone --no-checkout https://github.com/yhq777/MacRemoteCurtain.git RemoteCurtain-pr1 &&
cd RemoteCurtain-pr1 &&
git checkout --detach 8fabe8efe421a0aaeec34d92b3c1beb614220659 &&
git rev-parse HEAD
```

停下来核对最后一行的完整提交号。若有错误或目录已存在，先解决再继续。保持在刚进入的 `RemoteCurtain-pr1` 目录，使用同一个终端窗口运行以下命令。

```sh
(
  set -e
  test "$(git rev-parse HEAD)" = 8fabe8efe421a0aaeec34d92b3c1beb614220659
  case "$(uname -m)" in
    arm64)  target=arm64-apple-macos11 ;;
    x86_64) target=x86_64-apple-macos10.15 ;;
    *) exit 1 ;;
  esac
  mkdir -p build
  xcrun swiftc -target "$target" Sources/UUDetection.swift Tests/main.swift -o build/test-uu
  build/test-uu
  scripts/build.sh
  codesign --verify --strict build/RemoteCurtain.app
)
```

检测测试应输出 `UU detection tests passed`，应用生成在 `build/RemoteCurtain.app`。签名验证检查本机构建产物的完整性。这里用的是临时签名，没有 Apple 公证。来源不清楚、验证失败或设备策略不允许时，停在这一步，勿关闭系统安全检查。

## 安装和分辨副本

1. 在现场结束远程连接。若已有旧版，从菜单关闭其登录启动、退出并确认画面恢复。把旧副本另存到安全位置，避免两个副本同时运行。另开一个终端，在 Mac Remote Ready 目录运行 `sh check.sh`，确认未见旧进程。
2. 用访达把刚编译的 `build/RemoteCurtain.app` 复制到「应用程序」。保留构建目录。回到原终端的 `RemoteCurtain-pr1` 目录，运行下面的命令比较可执行文件，不打印路径。若装在个人应用程序文件夹，把第二个路径改为 `"$HOME/Applications/RemoteCurtain.app/Contents/MacOS/RemoteCurtain"`。

```sh
if cmp -s build/RemoteCurtain.app/Contents/MacOS/RemoteCurtain \
          /Applications/RemoteCurtain.app/Contents/MacOS/RemoteCurtain; then
  echo '与这次构建一致'
else
  echo '文件不同或不可读，请先核对安装位置'
fi
```

3. 只打开刚核对过的副本。构建脚本可能显示旧标签或 `0.0.0-dev`，单看「关于」无法判断。上面的比较只验证本次复制的主程序，不验证其他版本或另一次编译。
4. 菜单中选「自动」和「UU远程」，先试「gamma 置零」。记住本地快捷键 **Control + Option + Command + B**，可退出本次黑屏。先在没有敏感内容的桌面上试恢复，再开始依赖它。
5. 需要每次登录启动时，应用应先放在「应用程序」，再勾菜单的「开机启动」。在「系统设置 → 通用 → 登录项与扩展」检查是否待批准。等下次方便重启并完成用户登录，重新检查进程、菜单并实连一次。注册成功不代表能在 FileVault 解锁和用户登录之前生效。

## 手机连接时这样验

- 初试时不要叠加 UU 隐私屏保。手机连入桌面并等几个检测周期，在手机上点开帘子菜单。检查状态是否识别 UU 并进入黑屏。观察现场每块实体屏，手机上应能清楚看到并控制空白测试窗口。
- gamma 方式通过改变显示输出把画面置黑。遇到 DisplayLink、转接器、色温软件干扰或一块屏仍亮时，可在现场逐屏试「遮罩窗口」。后者可能也被远端捕获。任何一端显示异常，立即恢复，改用已验证的方式。
- 正常退出前先从远端锁屏。断开后自动模式默认延迟约 6 秒恢复，轮询会带来额外等待。现场核对恢复后仍要验证身份。再单独测试异常掉线。
- 现场仍黑时先按上面的快捷键，或从菜单「关闭」「退出（恢复屏幕）」。UU 自带防窥的解锁键不同，默认是 `Control + Option + P`。

## 为什么有时检测不到

[固定提交的检测代码](https://github.com/yhq777/MacRemoteCurtain/blob/8fabe8efe421a0aaeec34d92b3c1beb614220659/Sources/UUDetection.swift)会检查被控进程 `UURemoteServer` 的活动电源请求。类型要是 `PreventUserIdleDisplaySleep`，名称要是 `UURemote Disable Display Sleep`，级别要大于零。原有连续两次 UDP 达标的判断保留作后备。普通的 `Wake Up Display` 可能在断开后残留。

`check.sh` 只从当前文本快照中匹配进程、名称和类型，未读取完整的 IOKit 级别，也不统计网络套接字。单次「未见」不证明没有连接。UU 版本变化可能改变这些信号。PR 每约两秒检查一次，现场验证过的本机原型有独立的更快轮询，两者的响应时间不能等同。详见[实测范围](verify.md#实测范围)。
