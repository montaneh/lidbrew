<p align="center"><a href="README.md">English</a> · <strong>简体中文</strong></p>

<p align="center">
  <img src="Assets/LidBrew.png" width="132" alt="LidBrew 标志，戴橙色眼镜的眨眼人像和薄荷绿咖啡杯">
</p>

<h1 align="center">LidBrew</h1>

<h3 align="center">Your agents need coffee. You need sleep.</h3>

<p align="center">你的 AI 需要咖啡，而你需要睡眠。</p>

<p align="center">
  <a href="https://montaneh.github.io/lidbrew-site/zh/">官网</a> · <a href="https://montaneh.github.io/lidbrew-site/LidBrew-2.4.5-universal.dmg">下载 DMG · 2.4.5</a> · <a href="#从源码构建">从源码构建</a> · <a href="#第一次使用">第一次使用</a> · <a href="#常见问题">常见问题</a>
</p>

**AI 没下班，我也不敢睡。**

凌晨一点，Codex 还在改代码，Claude Code 还在跑测试。你伸手想合盖，又犹豫了。Mac 一睡，任务会不会又断了？

**今晚，你先睡。** LidBrew 是一款 macOS 菜单栏工具，让 MacBook 合盖后也能继续运行 AI 任务。确认两项任务都在跟踪，看到「可以合盖了」，就能锁屏、合盖，安心去睡。

<p align="center">
  <img src="website/overnight.webp" width="640" alt="使用前，熬夜守着任务进度。使用后，MacBook 合盖放在桌上，AI 继续工作，你安心入睡。">
</p>

最后一项跟踪任务完成或停止后，LidBrew 会等待 **60 秒**。

- **仍然合盖** → 恢复系统睡眠设置，主动请求 Mac 进入睡眠。
- **已经开盖** → 只恢复系统睡眠设置，你可以继续工作。
- **缓冲期内又有任务开始** → 取消倒计时，继续保持唤醒。

<p align="center">
  <img src="Assets/Previews/home-zh.png" width="47%" alt="浅色待机界面，选择时间上限、合盖、任务跟踪和供电方式">
  <img src="Assets/Previews/active-zh.png" width="47%" alt="深色运行界面，显示可以合盖、剩余时间和两个正在跟踪的 AI 任务">
</p>

[Codex](https://montaneh.github.io/lidbrew-site/zh/guides/codex/) · [Claude Code](https://montaneh.github.io/lidbrew-site/zh/guides/claude-code/) · [兼容性](https://montaneh.github.io/lidbrew-site/zh/compatibility/) · [睡眠测试](https://montaneh.github.io/lidbrew-site/zh/tests/sleep/) · [版本说明](RELEASES.md)

> [!IMPORTANT]
> 合盖运行时，请把 MacBook 放在通风的硬质桌面上。**装包前请点「结束唤醒」，确认已恢复睡眠设置。** LidBrew 无法识别电脑是否已放入背包。

## 安装

**macOS 14 或更新版本 · 原生支持 Apple 芯片和 Intel。** 以下两种方式任选一种。

**已经安装了 2.4.1 或更新版本？** 点击菜单栏咖啡杯，选择「检查更新…」。如果正在守护任务，LidBrew 会等守护结束后再重启。

### 下载 DMG

1. [下载 LidBrew 2.4.5 通用安装包](https://montaneh.github.io/lidbrew-site/LidBrew-2.4.5-universal.dmg)（[SHA-256](https://montaneh.github.io/lidbrew-site/SHA256.txt)）。
2. 打开 DMG，将 LidBrew 拖入「应用程序」，从那里启动。

无需终端或开发工具。当前版本使用本地签名，未经 Apple 公证，macOS 可能阻止打开。

### 从源码构建

需要 **macOS 14 或更新版本**、Git 和 Swift 编译器。仓库提供源码，以下步骤会在你的 Mac 上构建应用。

如果还没有安装 Xcode 命令行工具，先在「终端」运行 `xcode-select --install`，等待安装完成。然后执行以下命令。

```sh
git clone https://github.com/montaneh/lidbrew.git
cd lidbrew
./build.sh
open build/LidBrew.app
```

首次构建会联网下载 Sparkle 2.11.1 并校验 SHA-256。脚本生成本地签名的通用版 `build/LidBrew.app`，无需 Apple 开发者账号。连接 Claude Code 或 Antigravity 前，请先把应用放在固定位置。

### 窗口与更新

- **关闭窗口**：关闭最后一个窗口时，可选「在后台继续守护」或「停止守护并退出」。勾选「记住我的选择」可跳过提示。点击菜单栏咖啡杯重新打开，Dock 图标也会恢复。
- **更改选择**：前往「设置与任务历史 → 启动与更新 → 关闭最后一个窗口时」，可改回「每次询问」。
- **登录启动与更新**：在「启动与更新」中按需开启。早于 2.4.1 的版本需要手动升级一次。自行修改过代码的用户建议从源码更新，避免发布版覆盖本地改动。
- **语言**：默认跟随系统。点击「…」切换中文和英文。

## 第一次使用

**想先打开 LidBrew，之后再发任务？** 自动守护默认开启，保持菜单栏应用运行即可。合盖需另行授权并开启「自动守护时允许合盖」。在「设置与任务历史 → 客户端」选择来源。

- **Antigravity**　点击「连接」并重启客户端。LidBrew 将 [任务事件](https://antigravity.google/docs/hooks/?tab=ide) 写入配置 `~/.gemini/config/hooks.json`，只保存会话 ID、事件类型和时间。移动或卸载应用前请先断开。
- **Grok Bot、Gemini、豆包桌面版（实验性）**　在「客户端」中分别开启。跟踪不依赖屏幕、窗口或辅助功能权限。Gemini 读取诊断日志的请求和响应结束事件，豆包按会话标识匹配前端日志中的开始和结束，Grok Bot 在本地消息缓存中按请求标识匹配用户消息和文字回复。文件可能包含聊天正文，LidBrew 只提取状态、时间与标识用于本地匹配，不保存或上传正文。每个应用最多计为一项。

首次读取回看约 30 分钟。客户端更新、缓存延迟、取消、非文字回复和日志缺失可能导致漏判或延迟。合盖前确认每个应用都显示「生成中」。未识别时请使用手动定时守护并关闭任务跟踪。

连续三次检测到空闲或应用退出后才结束该应用的跟踪。若已开启的客户端状态不可读，结束守护时只恢复系统设置，不主动请求睡眠。持续生成状态不代表有新进展，不限时模式仍有 30 分钟无进展保护。

**手动启动**　在主界面点「手动守护」即可自行选择时限。点「自动守护」可切回默认模式。运行中切换不会中断当前守护，新模式在本次结束后生效。关闭「跟踪 AI 任务」后，无需运行 AI 任务也可立即启动。

1. **打开 LidBrew**，建议首次使用时接上电源，保留默认的自动守护。开盖运行无需合盖授权。
2. **如需合盖**，启用「合盖后继续运行」，按提示完成管理员授权。
3. **启动 AI 任务**。Codex 可直接识别。Claude Code 需先在「权限与连接」中连接并重启客户端。手动模式下，点击「手动启动」。
4. **等到「可以合盖了」**，确认任务数，按 ⌃⌘Q 锁屏后再合盖。

结束守护不会取消 AI 任务，但 Mac 睡眠可能暂停本地任务。

### 选哪种模式？

| 想做的事 | 推荐设置 |
| --- | --- |
| 让 AI 跑完再休息 | 选「不限时」，开启任务跟踪 |
| 最多再跑 4 小时 | 选「4 小时」，开启跟踪。任务提前结束会提前释放唤醒，到达上限也会停止保护 |
| 让屏幕熄灭，保持电脑工作 | 关闭「合盖后继续运行」，保持开盖，无需合盖授权 |
| 没有电源，也想合盖运行 | 关闭「仅接电运行」。电池供电降至 20% 时停止保护 |
| 下载文件、编译，或运行无法识别的任务 | 关闭「跟踪 AI 任务」，选 1、4、8 或 12 小时。若选不限时，请记得手动结束 |

## 自动守护

如需仅手动启动，在**设置与任务历史**关闭「AI 任务开始时自动保持唤醒」。保持 LidBrew 运行，它会检测活跃任务和新会话。

自动守护默认仅防止开盖时的空闲睡眠。要在合盖后继续运行，请先在「权限与连接」里完成**合盖一次授权**，再开启「自动守护时允许合盖」。

自动守护使用不限时模式的供电偏好。重新启动应用时，不限时模式默认恢复为仅接电运行。手动停止后，同一个任务不会立刻重新触发守护。退出 LidBrew 后，自动守护也会停止。

### 温度、通知和历史

- **温度**　菜单栏显示可用芯片传感器中的最高读数。默认保护阈值为 85 ℃，可在 60–95 ℃ 之间调整。部分机型或系统版本可能不提供读数。 Intel Mac 使用系统热状态保护，不显示芯片温度。
- **通知**　在「温度与通知」里打开「任务结束通知」，并允许 macOS 发送通知。
- **历史**　在「任务历史」查看最近 100 条记录，包括任务来源、结果、起止时间和运行时长。

## 电源快捷操作

点击菜单栏的 LidBrew 图标，或打开主窗口右上角的「…」。

- **立即熄屏** 只关闭显示器，保留当前守护。若尚未开启守护，Mac 仍按系统设置睡眠。
- **立即睡眠** 结束本次守护，确认系统允许睡眠后直接请求睡眠，无需等待任务完成。本地任务可能暂停。

## 常见问题

### 三个桌面客户端都无法识别怎么办？

确认桌面应用已启动，并在「客户端」中开启跟踪。若没有事件，请开启新对话后再检查。

### 为什么「手动启动」是灰色的？

先看窗口顶部的供电提示。使用电池时，如果开启了「仅接电运行」，请接上电源或关闭该选项。

### 为什么没有找到任务？

先确认 AI 正在执行任务。只打开聊天窗口不会产生运行中的任务。Claude Code 需要连接本地事件接口；如果移动过 LidBrew，请断开后在新位置重新连接。对于不支持的客户端，可以关闭跟踪并选择固定时长。

### 哪些任务可能被漏掉？

LidBrew 依赖本地事件和客户端缓存。其他客户端、远程任务，以及 AI 启动后独立运行的后台进程可能不在统计内。**如果还有不能中断的本地工作，请在合盖前核对任务数，必要时改用定时模式。** 保持唤醒也无法解决网络断开、服务超时或等待人工确认的问题。

### 不限时会一直运行吗？

仍有保护条件。拔电（开启仅接电时）、低电量、温度达到阈值、系统报告严重过热或无法确认供电安全时，LidBrew 会解除防睡眠。不限时并开启任务跟踪时，读取事件失败或连续 30 分钟没有识别到进展也会结束保护。长时间静默的任务可能被提前判定为停滞，持续产生输出的异常循环也可能继续运行。

### 如何确认 Mac 真的睡着了？

开盖后，在终端运行以下命令，查看合盖期间是否有进入睡眠及唤醒记录。

```sh
pmset -g log | grep -E 'Entering Sleep state|Wake from' | tail -10
```

`SleepDisabled = 0` 只表示系统允许睡眠。实际是否睡眠以系统日志为准。手动结束、到达时限、保护触发或盖板状态不明时，LidBrew 不主动请求睡眠。

## 权限与隐私

<details>
<summary>任务跟踪会读取和保存什么？</summary>

- **Codex**　从 `~/.codex/sessions` 中最近 24 小时有更新的 rollout 日志识别任务，跟踪期间增量读取并发现新会话。识别依赖本地日志格式。
- **Claude Code**　连接时向 `~/.claude/settings.json` 合并 [Claude Code hooks](https://code.claude.com/docs/en/hooks)。事件记录保存在 `~/Library/Application Support/LidBrew/Events`，只包含会话标识、事件类型和时间。断开连接只移除接入配置，不删除已有记录。
- LidBrew 在本机处理任务事件，不上传或另存对话内容和工具输入。任务历史仅保留最近 100 条，事件文件单独存放。

</details>

<details>
<summary>为什么需要管理员权限？一次授权做了什么？</summary>

开盖模式使用 `caffeinate -i` 防止空闲睡眠。合盖模式通过 `pmset -a disablesleep 1` 暂时关闭全系统睡眠，结束时恢复为 0。若系统原本已经禁用睡眠，LidBrew 会拒绝接管。请避免同时使用其他修改该设置的工具。

手动模式可以逐次授权。可选的一次授权会在 `/Library/PrivilegedHelperTools` 下安装由 root 持有的专用守护脚本，在 `/private/etc/sudoers.d` 下添加限定当前用户的规则。**同一账户下的其他程序也能免密调用该固定脚本**，该规则不授予任意命令的管理员权限。

守护程序检查应用进程、运行标记和供电。不限时模式下，约 60 秒未收到应用心跳时会尝试恢复设置。若更新涉及守护脚本，请先撤销再重新授权。

</details>

<details>
<summary>如何卸载或恢复异常退出后的睡眠设置？</summary>

在「设置」底部点击「卸载 LidBrew」并确认。它会结束守护、关闭登录启动、撤销合盖助手、移除客户端接入配置、清理本地事件与偏好，然后把应用移到废纸篓。撤销授权可能需要管理员确认。不会删除 AI 客户端或聊天记录。

异常断电或守护程序被强制终止时，运行 `pmset -g` 检查 `SleepDisabled`。仅在确认是 LidBrew 遗留的值为 1 时，运行 `sudo pmset -a disablesleep 0`，然后再次检查。

</details>

## 开发与验证

在仓库根目录构建并运行测试。

```sh
./build.sh
swiftc Protection.swift Clients.swift Integration.swift Checks.swift -o build/checks
build/checks
bash test.sh
bash integration-test.sh
```

`test.sh` 模拟供电和守护逻辑。`integration-test.sh` 会短暂创建防空闲睡眠断言，使用模拟的盖板状态和睡眠调用，不会让 Mac 真的睡眠。实机验证时请先保存其他工作，用短任务测试，并在开盖后核对系统日志。

## 许可证

源代码采用 [MIT 许可证](LICENSE)。头像、Logo、图标、插画等美术素材保留所有权利，仅允许随项目在本地构建和运行时展示。详见[素材使用说明](ASSETS.md)。
