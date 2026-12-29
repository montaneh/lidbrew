# LidBrew for Mac

[English](#252--build-22) · [简体中文](#252-构建-22)

## 2.5.2 · Build 22

December 29, 2026 · macOS 14 or later · Apple silicon and Intel

[Universal DMG](https://lidbrew-downloads.sedanhmt.workers.dev/github/en/LidBrew-2.5.2-universal.dmg) · [Alternative download](https://montaneh.github.io/lidbrew-site/LidBrew-2.5.2-universal.dmg)

- **See which apps are working.** The main window and menu bar show the count for each app. You can tell two Codex tasks apart from one Codex task and one Grok Bot request.
- When an app finishes its last task while another app is still working, its name stays visible for 15 seconds with a “just ended” note. This does not add a task or extend protection.
- On 2.4.1 or later, use the menu bar coffee cup and choose **Check for Updates…**. If installation is waiting, finish your tasks, open the lid and click **Stop**.

## 2.5.2 构建 22

2026 年 12 月 29 日 · macOS 14 及以上 · Apple 芯片及 Intel

[通用版 DMG](https://lidbrew-downloads.sedanhmt.workers.dev/github/zh/LidBrew-2.5.2-universal.dmg) · [备用下载](https://montaneh.github.io/lidbrew-site/LidBrew-2.5.2-universal.dmg)

- **一眼看清任务来自哪里。** 主界面和菜单栏按客户端显示数量，能区分「Codex ×2」和「Codex ×1 · Grok Bot ×1」。
- 如果还有其他客户端在运行，已结束的客户端会显示 15 秒「刚结束」提示。提示不计入任务数，也不会延长守护。
- 2.4.1 及以上版本可点击菜单栏咖啡杯，选择「检查更新…」。若安装正在等待，请在任务完成后开盖，点「结束唤醒」。

**SHA-256** · `LidBrew-2.5.2-universal.dmg`

```text
09d358581125f2b7c61d76f047772372e79c14636da745642eb790c5874c8e54
```

[Build source / 构建源码](https://github.com/montaneh/lidbrew/commit/86f589daa210f8916851fa52bb713913d3d7ab83) · [Sparkle feed / 更新源](https://montaneh.github.io/lidbrew-site/appcast.xml)

This preview is locally signed and has no Apple notarization. Sparkle verifies the feed and download signatures.

预览版采用本地签名，未经 Apple 公证。Sparkle 会验证更新源和安装包的签名。

---

## 2.5.1 · Build 21

December 29, 2026 · macOS 14 or later · Apple silicon and Intel

[Universal DMG](https://lidbrew-downloads.sedanhmt.workers.dev/github/en/LidBrew-2.5.1-universal.dmg) · [Alternative download](https://montaneh.github.io/lidbrew-site/LidBrew-2.5.1-universal.dmg)

- **Keep awake with lid closed** stays in the main window. With your Mac open, switch it on or off during an Automatic or Manual session. Task tracking, the timer and the one-minute countdown continue.
- One-time authorization now enables closed-lid protection by default. Automatic mode remembers your choice, including an earlier opt-out. Wait for **Safe to close the lid** before closing your Mac.
- Battery, temperature and stalled-task protections still apply. Keep your Mac ventilated and confirm it’s asleep before packing it.
- On 2.4.1 or later, use the menu bar coffee cup and choose **Check for Updates…**. If installation is waiting, finish your tasks, open the lid and click **Stop**.

## 2.5.1 构建 21

2026 年 12 月 29 日 · macOS 14 及以上 · Apple 芯片及 Intel

[通用版 DMG](https://lidbrew-downloads.sedanhmt.workers.dev/github/zh/LidBrew-2.5.1-universal.dmg) · [备用下载](https://montaneh.github.io/lidbrew-site/LidBrew-2.5.1-universal.dmg)

- **「合盖后继续运行」始终显示在主界面。** 开盖时，自动和手动守护都能直接切换。任务跟踪、剩余时长和结束倒计时保持不变。
- 完成一次授权后默认开启合盖守护。自动模式会记住你的选择，升级也会保留此前手动关闭的设置。请等到「可以合盖了」再合盖。
- 保留低电量、过热和任务停滞保护。运行时保持通风，装包前确认 Mac 已睡眠。
- 2.4.1 及以上版本可点击菜单栏咖啡杯，选择「检查更新…」。若安装正在等待，请在任务完成后开盖，点「结束唤醒」。

**SHA-256** · `LidBrew-2.5.1-universal.dmg`

```text
93fdaf234cc243c6cde946ed5cb4292c6527790547ad32d2ff017926e7f6bf95
```

[Build source / 构建源码](https://github.com/montaneh/lidbrew/commit/7dbf4fd42812cb2f7540583c0187030e5d75adc8) · [Sparkle feed / 更新源](https://montaneh.github.io/lidbrew-site/appcast.xml)

This preview is locally signed and has no Apple notarization. Sparkle verifies the feed and download signatures.

预览版采用本地签名，未经 Apple 公证。Sparkle 会验证更新源和安装包的签名。

---

## 2.5.0 · Build 20

December 29, 2026 · macOS 14 or later · Apple silicon and Intel

[Universal DMG](https://montaneh.github.io/lidbrew-site/LidBrew-2.5.0-universal.dmg) · [Try Stay online](https://montaneh.github.io/lidbrew-site/#stay-online)

- **Stay online is now on by default.** In Automatic mode, your Mac stays awake between tasks while plugged in. Lock the screen or turn off the display. For phone access, set up remote access first, keep Codex open and stay connected to the internet.
- **Want sleep after work?** Turn off Stay online. LidBrew restores normal sleep settings one minute after the last tracked task ends and asks macOS to sleep only if the lid is still closed and checks pass.
- **On battery** turn off Power adapter only for this launch. Battery protection stops at 20%. Thermal and task safety checks still apply. Closed-lid use requires authorization.
- From 2.4.1 or later, choose **Check for Updates…** in the menu bar. For older versions, install the DMG once.

## 2.5.0 构建 20

2026 年 12 月 29 日 · macOS 14 及以上 · Apple 芯片及 Intel

[通用版 DMG](https://montaneh.github.io/lidbrew-site/LidBrew-2.5.0-universal.dmg) · [体验随时在线](https://montaneh.github.io/lidbrew-site/zh/#stay-online)

- **「随时在线」默认开启。** 自动守护下，Mac 充电时即使没有任务也继续待命，可以锁屏或熄屏。想用手机发任务，请提前设置好远程连接，保持 Codex 运行、Mac 联网。
- **想让 Mac 忙完就睡？** 关闭「随时在线」。最后一个跟踪任务结束一分钟后，开盖只恢复设置，合盖且复查通过则请求睡眠。
- **使用电池待命**时，关闭「仅充电时运行」，本次启动有效。电量降至 20% 时停止守护。过热和任务异常保护仍然有效，合盖运行仍需授权。
- 2.4.1 及以上版本可在菜单栏选择「检查更新…」，更早的版本需手动安装一次 DMG。

**SHA-256** · `LidBrew-2.5.0-universal.dmg`

```text
a1c340695df51d51fbb3d9ccf07ae420510c4d6e41b2e7d48c93da70d40c3223
```

[Build source / 构建源码](https://github.com/montaneh/lidbrew/commit/066f42ba8d42d4943dd5ff7426212adc144eaab1) · [Sparkle feed / 更新源](https://montaneh.github.io/lidbrew-site/appcast.xml)

This preview is locally signed and has no Apple notarization. Sparkle verifies the feed and the download.

预览版采用本地签名，未经 Apple 公证。Sparkle 会验证更新源和安装包的签名。

---

## 2.4.5 · Build 19

December 29, 2026 · macOS 14 or later · Apple silicon and Intel

[Universal DMG](https://montaneh.github.io/lidbrew-site/LidBrew-2.4.5-universal.dmg) · [Installation](README.md#install)

- **Can I close the lid?** The main window and menu bar now show one of three messages. A green check means closed-lid protection is confirmed. An orange warning tells you to keep the lid open and explains why. A gray moon means no tracked tasks remain.
- LidBrew checks whether protection is still active. An unreadable task status no longer looks like an empty task list.
- On 2.4.1 or later, click the coffee cup in the menu bar and choose **Check for Updates…**. LidBrew defers relaunch while protection is active. Earlier versions need one manual DMG installation.

## 2.4.5 构建 19

2026 年 12 月 29 日 · macOS 14 及以上 · Apple 芯片及 Intel

[通用版 DMG](https://montaneh.github.io/lidbrew-site/LidBrew-2.4.5-universal.dmg) · [安装方法](README.zh-CN.md#安装)

- **现在能不能合盖？** 主窗口和菜单栏同步显示「可以合盖了」「请暂时不要合盖」或「暂无任务，可以合盖休息」。看到橙色提醒时，主窗口会告诉你原因。
- 只有确认合盖守护仍然生效才会显示绿色对勾。无法读取任务状态时，不会误报「暂无任务」。
- 2.4.1 及以上版本可点击菜单栏咖啡杯，选择「检查更新…」。守护结束后才会重启。更早版本需先手动安装一次新版 DMG。

**SHA-256** · `LidBrew-2.4.5-universal.dmg`

```text
ab30e537ed18604646c59b5acf75a12e8c1e2afc0d57e6c2110d5c9590f9d574
```

[Build source / 构建源码](https://github.com/montaneh/lidbrew/commit/9ce954cd0d8244f3aa5cbb38f7c85e11313e3107) · [Sparkle feed / 更新源](https://montaneh.github.io/lidbrew-site/appcast.xml)

The app is locally signed and has no Apple notarization. Sparkle verifies the signed feed and the download.

应用采用本地签名，未经 Apple 公证。Sparkle 会验证更新源和安装包的签名。

---

## 2.4.4 · Build 18

December 28, 2026 · macOS 14 or later · Apple silicon and Intel

[Universal DMG](https://montaneh.github.io/lidbrew-site/LidBrew-2.4.4-universal.dmg) · [Installation](README.md#install) · [Compatibility](https://montaneh.github.io/lidbrew-site/compatibility/)

- **Remember your last-window choice.** Keep LidBrew running in the menu bar or stop protection and quit. Select **Remember my choice** to skip the prompt next time. Change it under **Settings & History → Startup & updates → When closing the last window**.
- This preference needs no new permission. Automatic closed-lid use still needs one-time administrator authorization and its own switch.
- This preview is locally signed and has no Apple notarization. macOS may block launch. Gemini, Doubao and Grok Bot desktop tracking remain experimental. Check the task list before closing the lid.

## 2.4.4 构建 18

2026 年 12 月 28 日 · macOS 14 及以上 · Apple 芯片及 Intel

[通用版 DMG](https://montaneh.github.io/lidbrew-site/LidBrew-2.4.4-universal.dmg) · [安装方法](README.zh-CN.md#安装) · [兼容性](https://montaneh.github.io/lidbrew-site/zh/compatibility/)

- **关闭最后一个窗口时可以记住选择。** 选择在后台继续守护，或停止守护并退出。勾选「记住我的选择」后不再每次询问。可在「设置与任务历史 → 启动与更新 → 关闭最后一个窗口时」修改。
- 这项偏好无需新权限。自动合盖运行仍需管理员一次授权，并开启「自动守护时允许合盖」。
- 预览版采用本地签名，尚未经 Apple 公证，macOS 可能阻止启动。Gemini、豆包和 Grok Bot 桌面版为实验性支持，合盖前请核对任务列表。

**SHA-256** · `LidBrew-2.4.4-universal.dmg`

```text
4e8ed224bda678242c50441ad6133eae962b0dce1ef9dc48c6b1783953a1f257
```

[Source change for this feature / 本次功能改动](https://github.com/montaneh/lidbrew/commit/ae5ef0d1efcc4075ccce574fa1ea0a720c639c95) · [Sparkle feed / 更新源](https://montaneh.github.io/lidbrew-site/appcast.xml)

The source link documents the change. The original DMG does not have a verified build commit.

源码链接用于查看功能改动。原始安装包的构建提交尚未核实。
