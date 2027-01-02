export const home = version => ({
online:['Stay online','随时在线'],
phoneHeadline:['Close the lid. Keep going on your phone.','合上电脑，带着手机继续工作。'],
phoneLink:['Phone setup ↓','手机接续指南 ↓'],
phoneTest:['Tested on power · LidBrew 2.6.0 preview','接电实测 · LidBrew 2.6.0 测试版'],
phoneResult:['Lid closed at 15:10:39. The Mac ran a request from the phone at 15:11:01. The screen stayed dark until 15:11:22.','15:10:39 检测到合盖。15:11:01，Mac 执行了手机发来的指令。15:11:22，屏幕才亮起。'],
phoneGuide:['See the setup and test results →','查看连接步骤和实测记录 →'],
standbyTitle:['Same Mac.<br>Same Codex thread.','同一台 Mac，<br>接着刚才的对话。'],
standbyCopy:['You’re halfway out the door when you remember one last thing. “Run the tests when you’re done.” Send it in the same Codex thread on your phone. Your Mac does the work.','刚走到电梯口，想起漏说了一句「改完顺手跑一下测试」。打开手机上的 Codex，在原对话里补上。干活的还是桌上那台 Mac。'],
standbySetup:['Codex handles remote access. LidBrew keeps your Mac awake. Plug in, stay connected, turn on Stay online, and try connecting from your phone before you leave.','Codex 负责远程连接，LidBrew 让 Mac 保持清醒。先接电、联网，开启「随时在线」并用手机试连。'],
automatic:['Automatic','自动守护'],
tryControls:['Try the switches','试试这两个开关'],
onlineHint:['Stay awake even without AI tasks','即使没有 AI 任务也保持唤醒'],
adapter:['Power adapter only','仅充电时运行'],
adapterHint:['Resets to on when LidBrew restarts','每次启动 LidBrew 时默认开启'],
outcomes:[[
'On power or battery, protect active tasks only. Stop at 20% on battery.',
'Protect tasks while plugged in. Unplugging ends protection.',
'Stay awake between tasks, even on battery. Protection stops at 20% on battery.',
'By default, your Mac stays awake between tasks while plugged in. Unplug to stop.'
],[
'有任务才守护。可以使用电池，电量降至 20% 时停止。',
'充电且有任务时才守护。拔电后停止守护。',
'拔电后也随时在线，即使没有任务。电量降至 20% 时停止守护。',
'充电时随时在线，任务结束后继续待命。拔电后停止守护。'
]],
contrast:['Before & after','使用前后'],
sceneTitle:['Your AI keeps working. You can step away.','AI 还在忙，你可以先走开。'],
before:['Before LidBrew','没有 LidBrew'],after:['With LidBrew','有了 LidBrew'],
lateNight:['My agent’s still up. So am I.','AI 没下班，我也不敢睡。'],
lateNightLine:['“It’s 1 a.m. If I close the lid, will I lose the connection again?”','「都凌晨一点了。现在合盖，任务会不会又断了？」'],
bedtime:['You can call it a night.','今晚，你先睡。'],
bedtimeLine:['Close the lid when prompted. Your agent keeps working. Want your Mac to sleep afterward? Turn off Stay online.','看到「可以合盖了」，就安心睡。想让 Mac 忙完也休息，关闭「随时在线」即可。'],
wedge:['Afraid to close the lid.','端着Mac，走到哪儿都不敢合'],
wedgeLine:['“I carry my Mac half-open so my agent keeps coding.”','「AI 还在写代码。就走这几步，我也不敢合盖。」'],
snap:['Snap it shut and go.','咔哒一声，轻松合盖走人。'],
snapLine:['“AI’s still coding.”','「电脑合上了，AI 还在写。」'],
vent:['Keep vents clear. Stop protection. Confirm sleep before packing.','运行时保持通风。装包前请结束守护，确认 Mac 已睡眠。'],
peek:['Coffee for me. My screen for everyone.','排队点个单，电脑屏幕隐私裸奔。'],
peekLine:['“I didn’t dare lock it. Now everyone can read my code and chats.”','「怕任务中断，不敢锁屏。这下代码和聊天记录，谁都看得见。」'],
darkScreen:['Lock your Mac. AI keeps working.','锁屏，AI照样工作。'],
darkLine:['“Screen off. AI on.”','「屏幕休息，AI 不休息。」'],
lockHint:['Press ⌃⌘Q to lock. A dark screen isn’t always locked.','离座前按 ⌃⌘Q 锁屏。「立即熄屏」只关闭显示器。'],
how:['How it works','工作原理'],features:['Features','功能'],faq:['FAQ','常见问题'],download:['Download','下载'],get:['Download for Mac','下载 Mac 版'],play:['See it in action','观看演示'],eyebrow:['A menu bar app for Mac','Mac 菜单栏工具'],
headline:['Your agents<br>need coffee.<br><em>You need sleep.</em>','你的 AI 需要咖啡，<br><em>而你需要睡眠。</em>'],
sub:['LidBrew keeps your MacBook awake for Codex and Claude Code. Open the same Codex thread on your phone and pick up where you left off.','LidBrew 让 MacBook 合盖后也能继续运行 Codex 和 Claude Code。用手机打开原来的 Codex 对话，补一句，Mac 接着做。'],
guardLink:['Overnight safeguards','合盖后的三项保护'],
guardTitle:['What happens while I sleep?','我睡着以后，Mac 呢？'],
guards:[[
['heat','If your Mac gets hot','85','°C','On Macs with chip readings, this is the default cutoff for staying awake. LidBrew also checks macOS thermal pressure.','How heat checks work'],
['limits','If progress stops','30','min','In Automatic mode, LidBrew lets your Mac sleep after 30 minutes without progress across all active tasks.','What counts as progress'],
['after-tasks','When the last task ends','60','sec','Turn off Stay online first. After a quiet minute, LidBrew restores your settings. If the lid is closed and checks pass, it requests sleep.','What if a new task starts?']
],[
['heat','电脑太热了？','85','°C','芯片温度达到默认上限，守护就会停止。读不到温度时，仍会根据 macOS 的过热警告停止守护。','看不到温度怎么办？'],
['limits','AI 卡住了？','30','分钟','自动守护时，如果连续半小时都没检测到任何任务有进展，LidBrew 就会解除防睡眠。','怎么判断有没有进展？'],
['after-tasks','活儿都干完了？','60','秒','先关掉「随时在线」。任务结束满一分钟，没有新任务就恢复睡眠设置。仍合盖且复查通过，才请求睡眠。','第 59 秒又来任务呢？']
]],
guardNote:['Heat and stall cutoffs leave your apps open. macOS decides when to sleep.','温度或停滞保护触发后，LidBrew 不会关闭 AI 客户端。何时睡眠由 macOS 决定。'],
pack:['Before packing your Mac →','装包前须知 →'],
source:['View source on GitHub','查看 GitHub 源码'],
platform:['Free   ·   macOS 14+   ·   Apple silicon & Intel   ·   v'+version,'免费   ·   macOS 14+   ·   Apple 芯片和 Intel   ·   v'+version],
works:['Works with','支持的客户端'],doubao:['Doubao','豆包'],hook:['Who knows how long a task will take?','这次任务要跑多久？不用猜。'],
flow:[[
['Start a task. Or come back later.','Automatic mode keeps your Mac awake on power, even between tasks. To use the battery too, turn off Power adapter only. Protection stops at 20% on battery.'],
['Wait for the all-clear.','Turn on “Keep awake with lid closed” in the main window. Approve once when prompted. Check your tasks and wait for “Safe to close the lid.” Lock your screen, then close your MacBook.'],
['Want your Mac to sleep afterward?','Turn off Stay online. After 60 seconds without a tracked task, LidBrew restores normal sleep settings. If the lid is still closed and checks pass, it requests sleep. A new task cancels the countdown.']
],[
['现在发任务，或稍后再发','自动守护默认开启。充电时，没有任务也能待命。想用电池待命，关闭「仅充电时运行」即可。电量降至 20% 时停止守护。'],
['看到「可以合盖了」，再合盖','在主界面打开「合盖后继续运行」，按提示完成一次授权。任务运行中也能切换。核对任务，等提示出现后再锁屏、合盖。'],
['想让 Mac 忙完就睡？','关闭「随时在线」。最后一项任务结束 60 秒后，开盖只恢复原有设置，合盖且复查通过则请求睡眠。期间有新任务，倒计时就会取消。']
]],
slept:['Mac asleep','Mac 已睡眠'],test:['Task-based protection · In one plugged-in test, sleep began 69 seconds after the last task ended. Only Doubao was active at display-off.','任务守护实测 · 这次测试中，Mac 在充电。熄屏时仅豆包仍在运行，最后一项任务结束 69 秒后，Mac 进入睡眠。'],
tools:['Stay awake on your terms.','什么时候醒，什么时候睡，由你决定。'],
cards:[[
['Beyond AI tasks','Run a build, export a video or finish a download. Choose Manual, turn off tracking and set a timer for 1, 4, 8 or 12 hours. Unlimited is available too.'],
['A dark screen, a busy Mac','Turn off the display without stopping protection. Need to leave? Sleep Now ends protection and asks macOS to sleep, even with work in progress.'],
['Power and heat limits','Adapter power is the default. On battery, protection stops at 20%. The default temperature limit is 85°C on Macs with readable sensors.']
],[
['下载、渲染，也能守护','切换到手动守护，关闭任务跟踪，就能为编译、视频导出或大文件下载设置 1、4、8、12 小时的时限，也可以选择不限时。'],
['只关屏幕，任务照跑','在菜单栏选择「立即熄屏」，保留当前守护。临时要出门？选择「立即睡眠」会结束守护并请求睡眠，本地任务可能暂停。'],
['照看电量与温度','默认仅充电时运行。允许使用电池时，电量降至 20% 会停止守护。在可读取温度的 Mac 上，默认温度上限为 85°C。']
]],
questions:[[
['Can I continue a Codex task from my phone with my MacBook closed?','Yes, if Codex remote access is set up and your Mac stays awake, online, and running Codex. In a plugged-in test with a LidBrew 2.6.0 preview, we continued the same local task with the lid open, with the screen locked and off, and with the lid closed. LidBrew can’t wake a sleeping Mac.'],
['Can I wake my Mac from my phone?', 'Stay online keeps your Mac awake so you can reconnect through a remote service you’ve already set up. It can’t wake a sleeping Mac or restore a lost network connection. Set up Codex remote access and test it before leaving.'],
['Will my Mac sleep when the last task ends?', 'By default, Stay online keeps your Mac awake between tasks on power. Turn it off for a 60-second countdown after the last tracked task. A new task at second 59 cancels the countdown. Otherwise LidBrew restores normal sleep settings. With the lid open, it stops there. With the lid closed, it requests sleep only after the final checks pass.'],
['Can I hide LidBrew from the Dock?', 'Close the last window and choose Keep Running in Background, or select Keep in Menu Bar Only from More. Protection continues. Click the coffee cup and choose Open LidBrew to bring it back. Select Remember my choice to skip the prompt. Change it under Startup & updates.'],
['How do I get updates?', 'On 2.4.1 or later, click the menu bar coffee cup and choose Check for Updates. If an update is waiting, finish your tasks, open the lid and choose Stop. Enable automatic checks and downloads in Settings & History → Startup & updates. For earlier versions, install the latest DMG once.'],
['How do I install or remove LidBrew?','Drag LidBrew from the DMG to Applications. No Terminal or developer tools are needed. Choose Open at login in Settings if you want it to launch with your Mac. Uninstall LidBrew in Settings disconnects client integrations, removes LidBrew settings and history, and moves the app to Trash.'],
['Which AI clients can I use?','Codex works directly with local sessions. Connect Claude Code or Antigravity in Settings, then restart the client. Gemini, Doubao and Grok Bot desktop tracking is experimental. Enable each in Apps. Each desktop client counts as one activity.'],
['Do I need to keep a chat window open?','LidBrew tracks local events and caches, even when the display is off. Keep the app and your AI clients running. Client updates, missing logs and delayed cache writes can affect detection. Verify your tasks before closing the lid.'],
['How do I know the work is done?','Enable task notifications to get an alert when a tracked task ends. Open Settings & History for start times, durations and outcomes. Check the AI client for the actual result.'],
['What data does LidBrew keep?','Task tracking runs on your Mac. LidBrew uses status, identifiers and timestamps from local logs and caches without storing or uploading chat text. History shows the last 100 tasks. The download counter stores daily totals by version, source and language, with no visitor IDs.'],
['What if a task gets stuck?','LidBrew looks for activity in local agent events. In Automatic or Unlimited mode with tracking on, 30 minutes without progress across all active tasks ends protection. A quiet build can look stalled. One busy agent can mask another that is stuck. For a firm cutoff, use a timer. Sleep can pause local work.'],
['Can I put my MacBook in a bag?','Keep it on a hard, ventilated surface while it runs. LidBrew cannot detect a bag. Save your work, choose Sleep Now and confirm your Mac is asleep before packing it. A dark display alone does not confirm sleep.'],
['Why does closed-lid mode need permission?','LidBrew temporarily changes system sleep settings. One-time approval enables closed-lid protection by default. You can switch it on or off while tasks run. Keep the lid open while switching. Manual sessions can also be approved individually. Open-lid protection needs no administrator approval.'],
['What if my Mac has no temperature reading?','LidBrew still checks the macOS thermal state. Serious or critical thermal pressure ends protection, even without a chip reading. When readings are available, LidBrew also checks the hottest chip sensor it can read. The default cutoff is 85°C, adjustable from 60 to 95°C. LidBrew does not control the fans.']
],[
['MacBook 合盖后，能用手机继续同一个 Codex 任务吗？','可以，前提是 Mac 保持清醒、联网，Codex 正在运行且已配置远程访问。我们用接电的 MacBook 和 LidBrew 2.6.0 测试版，在开盖、锁屏熄屏和合盖时，都从手机继续了同一个本地任务。LidBrew 无法唤醒已睡眠的 Mac。'],
['可以用手机远程唤醒已经睡着的 Mac 吗？','不可以。「随时在线」能让 Mac 提前保持清醒。请先设置好 Codex 远程连接，离开前用手机试连。Mac 需要联网，Codex 也要保持运行。'],
['最后一个任务结束后，Mac 会自动睡眠吗？','自动守护默认开启「随时在线」，接电时任务结束后仍会待命。关掉它，最后一项跟踪任务结束后才开始倒计时。哪怕第 59 秒又来新任务，也会取消倒计时。满 60 秒没有新任务，开盖只恢复系统睡眠设置，合盖且复查通过才请求睡眠。'],
['能只保留菜单栏图标吗？','关闭最后一个窗口时选择「在后台继续守护」，或在「更多」里选择「仅在菜单栏运行」，守护会继续。点击菜单栏咖啡杯，选择「打开控制窗口」即可恢复。勾选「记住我的选择」可跳过提示，之后可在「启动与更新」中修改。'],
['如何更新？','2.4.1 及以上版本可点击菜单栏咖啡杯，选择「检查更新…」。若更新正在等待，请在任务完成后开盖，点「结束唤醒」。想自动检查和下载更新，请前往「设置与任务历史 → 启动与更新」。更早的版本需先手动安装一次新版 DMG。'],
['怎么安装和卸载？','打开 DMG，把 LidBrew 拖入「应用程序」，无需终端或开发工具。需要随 Mac 启动时，可在设置开启「登录时启动」。选择「卸载 LidBrew」会断开客户端、清理设置和历史，并把应用移至废纸篓。'],
['支持哪些 AI 客户端？','Codex 本地任务可直接识别。Claude Code 和 Antigravity 需在设置中连接后重启客户端。Gemini、豆包、Grok Bot 桌面版为实验性支持，需在「客户端」分别开启，每个应用最多计为一项。'],
['熄屏之后还能跟踪吗？','LidBrew 读取本地事件和缓存，不依赖聊天窗口一直可见。请保持应用和客户端运行。版本更新、日志缺失或缓存写入延迟可能影响检测，合盖前请确认任务已识别。'],
['怎么知道任务结束了？','开启「任务结束通知」即可接收提醒。在「设置与任务历史」查看开始时间、耗时和结束状态。具体执行结果请在 AI 客户端中确认。'],
['LidBrew 会记录哪些信息？','任务跟踪在 Mac 本地进行。LidBrew 从日志和缓存中匹配任务状态、标识和时间，不保存或上传对话正文。任务历史保留最近 100 条。下载统计仅按日期、版本、来源和语言汇总，不存储访客标识。'],
['如果 AI 卡住了怎么办？','LidBrew 通过本机记录的任务事件判断进展。自动守护或开启任务跟踪的不限时模式下，所有活跃任务连续 30 分钟都没有可识别的进展，守护就会结束。长时间没有输出的编译可能被误判，另一个任务的进展也可能掩盖单个任务的停滞。要限定最晚结束时间，可以用定时守护。睡眠可能暂停本地任务。'],
['可以直接把电脑放进背包吗？','请把运行中的 MacBook 放在坚硬、通风的表面。LidBrew 无法识别背包。装包前先保存工作，选择「立即睡眠」，确认 Mac 已睡眠再装包。屏幕熄灭时，电脑可能还醒着。'],
['为什么合盖需要管理员权限？','合盖运行需要临时更改系统睡眠设置。完成一次授权后，合盖守护默认开启。运行中也能在主界面直接切换，切换时请保持开盖。手动守护也可逐次授权。仅开盖运行无需管理员权限。'],
['看不到温度读数，还有保护吗？','有。LidBrew 会检查 macOS 的热状态。即使读不到芯片温度，系统报告严重或危急热状态时也会解除防睡眠。能读到温度时，还会检查可用芯片传感器中的最高读数。默认上限为 85°C，可在 60–95°C 之间调整。LidBrew 不控制风扇。']
]],
final:['Let your Mac take the night shift.','今晚，让 Mac 值夜班。'],top:['Back to top ↑','回到顶部 ↑'],
install:['One DMG for Apple silicon and Intel Macs running macOS 14 or later. Open the disk image, drag LidBrew to Applications, then launch it from there.','适用于 macOS 14 及以上的 Apple 芯片和 Intel Mac。打开 DMG，将 LidBrew 拖到右侧的「应用程序」，再从「应用程序」启动。'],
sign:['Preview build · Locally signed, not notarized by Apple. macOS may block it. Only open software you trust.','预览版采用本地签名，尚未经 Apple 公证，macOS 可能阻止打开。请仅运行你信任的软件。'],
dmg:['Download DMG · v'+version,'下载 DMG · v'+version],
states:[[
['Stay online','Safe to close the lid','Plugged in · Unlimited','Stay awake between tasks','00:24:16'],
['Lid closed','Still working','Waiting for Gemini','Your Mac stays awake','00:25:43'],
['Stay online','Standing by','All three tasks finished','Ready for your next task','00:26:11'],
['Lid closed','Back to work','Follow-up in the same Codex thread','Stay awake between tasks','00:32:08']
],[
['随时在线','可以合盖了','充电器供电 · 不限时','任务结束后继续待命','00:24:16'],
['已合盖','任务仍在继续','正在等待 Gemini','Mac 正保持唤醒','00:25:43'],
['随时在线','Mac 正在待命','3 个任务全部结束','等你发来下一项任务','00:26:11'],
['已合盖','又开工了','手机给原对话补了一句','任务结束后继续待命','00:32:08']
]]});
