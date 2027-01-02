import { caffeinateGuide } from './caffeinate.mjs';
// Verified against the indicated source snapshot. Review the text before changing this revision.
const snapshot = 'https://github.com/montaneh/lidbrew/blob/7dbf4fd42812cb2f7540583c0187030e5d75adc8/';
const list = items => '<ol>' + items.map(x => '<li>'+x+'</li>').join('') + '</ol>';
const table = rows => '<table>' + rows.map((row,i) => '<tr>' + row.map((x,j) =>
  i && j ? '<td>'+x+'</td>' : '<th scope="'+(i?'row':'col')+'">'+x+'</th>').join('')+'</tr>').join('')+'</table>';

export function guides(zh) {
  const t = (en,cn) => zh ? cn : en;
  const source = (file,lines) => '<a href="'+snapshot+file+'.swift#'+lines+'">'+file+'.swift ↗</a>';
  const closed = t(
    'Plug in your Mac. In the main window, turn on <b>Keep awake with lid closed</b> and approve the one-time administrator request if prompted. You can change this setting while tasks run. Keep the lid open while switching.',
    '给 Mac 充电。在主界面打开「合盖后继续运行」，首次使用时按提示完成一次管理员授权。任务运行中也能切换，切换时请保持开盖。');
  const confirm = t(
    'Check that every local task appears and wait for <b>Safe to close the lid</b>. Lock with ⌃⌘Q, then close the lid. Leave your Mac on a hard, ventilated surface.',
    '核对每项本地任务，等到显示「可以合盖了」。按 ⌃⌘Q 锁屏后合盖，让 Mac 留在通风的硬质桌面上。');
  const done = [t('What happens when the work ends?', '任务结束后会怎样？'),t(
    'By default, <a href="../../#stay-online">Stay online</a> keeps your Mac awake between tasks on power. Turn it off to restore normal sleep settings 60 seconds after the last task ends or stops. LidBrew requests sleep only if the lid is still closed and the final checks pass. Check the result in your AI client. A new task resets the wait.',
    '默认开启<a href="../../#stay-online">「随时在线」</a>，充电时 Mac 会继续待命。关闭该选项后，最后一项任务完成或中止满 60 秒，LidBrew 恢复原有睡眠设置。只有盖板仍关闭且复查通过，才向系统请求睡眠。期间有新任务，等待重新计时。')];
  const timer = t(
    'If detection is unreliable, keep the lid open or switch to <b>Manual</b>, turn off <b>Track AI tasks</b> and set a time limit. This timer can expire before work ends. It cannot tell when the last task finishes.',
    '识别不稳定时，先保持开盖。也可以切换到「手动守护」，关闭「跟踪 AI 任务」，选择有限时长。此时按时间停止，任务可能尚未完成，也不会随任务提前结束。');
  return [
    {
      path:'guides/codex/', label:'Codex',
      title:t('How to keep Codex running with your MacBook closed','MacBook 合盖后，怎么让 Codex 继续运行？'),
      teaser:t('Track local sessions without a plug-in.','直接识别本地会话，合盖前先核对任务。'),
      description:t('Keep Codex running with your MacBook closed. Set up remote access, continue a local task from your phone, and check where the work runs.',
                    '了解怎样让 MacBook 合盖运行 Codex，并从手机继续同一个本地任务。查看接电实测记录、远程访问设置与睡眠排查步骤。'),
      intro:t('LidBrew reads local Codex session events. You can open LidBrew first and leave Automatic on. Closed-lid use needs a separate permission.','LidBrew 可直接读取本机的 Codex 会话事件。可以先打开 LidBrew，让它在菜单栏等任务。要合盖运行，还需单独授权。'),
      sections:[
        [t('Your first closed-lid run','第一次合盖运行'),list([closed,t(
          'Leave <b>Automatic</b> on. Start a local Codex task. If Claude Code is running too, connect it separately and check both entries.',
          '保留默认的「自动守护」，启动一个本地 Codex 任务。如果还在跑 Claude Code，需另行连接，并确认两项任务都已列出。'),confirm])],
        [t('How do I continue a Codex task from my phone with the lid closed?','合盖后，怎么用手机继续 Mac 上的 Codex 任务？'),
          list([
            t('Plug in your Mac and keep it online. Set up remote access in Codex. With the lid open, select this Mac on your phone and open an existing thread. Put a harmless phrase in a test file that exists only in that Mac’s project folder.',
              '给 Mac 接上电源并保持联网。打开 Codex，设置远程访问。先开着盖，在手机上选择这台 Mac，打开原对话。在 Mac 的项目目录里准备一个只存在于本机的测试文件，写一句无敏感信息的话。'),
            t('In LidBrew, enable <b>Automatic → Stay online</b> and closed-lid protection. Approve the setup if prompted. Wait for <b>Safe to close the lid</b>, lock with ⌃⌘Q, and close the lid. Leave the Mac on a hard, well-ventilated surface.',
              '在 LidBrew 开启「自动守护 → 随时在线」和合盖守护，按提示授权。看到「可以合盖了」后，按 ⌃⌘Q 锁屏，合盖，把 Mac 留在通风的硬质桌面上。'),
            t('From the same thread on your phone, ask Codex to read the phrase in the test file. Check that it matches what you wrote on the Mac.',
              '用手机回到原对话，让 Codex 读出测试文件里的那句话。核对内容，确认任务仍在这台 Mac 上执行。')
          ]) +
          t('<p><b>Tested on power · LidBrew 2.6.0 preview</b></p>',
            '<p><b>接电实测 · LidBrew 2.6.0 测试版</b></p>') +
          t('<p>We used one active Codex thread on a plugged-in MacBook. With the lid open, with the screen locked and off, and with the lid closed, requests from the phone all read a test marker stored only on that Mac. In the closed-lid run, the Mac read the marker at 15:11:01. The display stayed off until 15:11:22.</p>',
            '<p>我们在一台接电的 MacBook 上，分别在开盖、锁屏熄屏和合盖时，用手机继续同一项 Codex 任务。三种状态下，Mac 都读出了只存在本机的测试标记。合盖那次，Mac 在 15:11:01 读出了标记，屏幕在 15:11:22 才亮起。</p>') +
          t('<p>We haven’t repeated this test on the public 2.5.2 release, on battery, or after a long idle period.</p>',
            '<p>正式版 2.5.2、电池供电和长时间空闲后重新连接尚未按这套步骤验证。</p>') +
          t('<p>If you lose the connection, check the Mac’s network and make sure Codex is still running. If the Mac is asleep, wake it first. LidBrew can’t wake it remotely or restore a lost connection.</p>',
            '<p>连不上时，先检查 Mac 的网络和 Codex 是否还在运行。如果 Mac 已睡眠，需要先唤醒它。LidBrew 无法远程唤醒电脑，也无法恢复断开的网络。</p>'), 'phone'],
        [t('Codex is open, but the count is zero','打开了 Codex，为什么任务数还是零？'),t(
          'An idle window does not count. Start a fresh local turn and check the task list again. LidBrew looks for recent session events in <code>~/.codex/sessions</code>. A remote job without a local event, a missing file or an older session can go undetected.',
          '只打开窗口不会计入任务。试着在本机发起一轮新任务，再看守护列表。LidBrew 从 <code>~/.codex/sessions</code> 读取近期会话事件。纯远端任务、日志缺失或会话过早都可能无法识别。')+'<p>'+timer+'</p>'],
        done,
        [t('Just want a dark display?', '开盖，只让屏幕休息'), t(
          'Leave <b>Keep awake with lid closed</b> off. With protection active, choose <b>Turn Display Off Now</b>. Lock separately with ⌃⌘Q before stepping away. Open-lid protection needs no administrator approval.',
          '保持「合盖后继续运行」关闭，确认守护已启动后点「立即熄屏」。离座前另按 ⌃⌘Q 锁屏。开盖守护无需管理员授权。')]
      ],
      refs:[source('main','L298-L310'),source('main','L333-L405'),source('Protection','L117-L147')]
    },
    {
      path:'tests/sleep/',label:t('Sleep test','睡眠测试'),
      title:t('What if a new task starts one second before sleep?', '如果第 59 秒又来一个 AI 任务，Mac 还会睡吗？'),
      teaser:t('See what cancels the 60-second countdown.','拆解 60 秒倒计时，看看第 59 秒来了新任务会怎样。'),
      description:t('A new task at second 59 cancels sleep. Follow the Codex and Claude Code test and see when LidBrew requests sleep or restores your normal settings.',
                    'Codex 结束后，Claude Code 在第 59 秒又开始，Mac 还会睡吗？查看可复现的测试步骤，了解 LidBrew 如何取消倒计时、重新计时并检查盖板。'),
      intro:t('Turn off Stay online to test task-based sleep. A new tracked task cancels the countdown. LidBrew waits for a full minute of inactivity after the last task ends again, then checks the lid before requesting sleep.','测试前请先关闭「随时在线」。检测到新任务时，倒计时会取消。等最后一项再次结束，LidBrew 会重新等满一分钟，再检查是否仍然合盖。'),
      sections:[
        [t('Two clients, three tasks, one clock','两个客户端、三项任务、一条时间线'),t(
          'These are simulated times in the Swift tests. The clock starts at zero. No Mac goes to sleep during this test.',
          '下面用 Swift 测试模拟会话事件，从第 0 秒开始计时。这个测试不会让真机进入睡眠。')+table(zh?[
          ['时间','活动任务','发生了什么'],['1 → 3 秒','1 → 2','Claude Code 和 Codex 先后开始。'],['4 秒','1','Claude Code 结束，Codex 还在运行。'],['5 秒','0','Codex 结束，开始等待 60 秒。'],['64 秒','1','已等 59 秒，新的 Claude Code 任务取消倒计时。'],['66 秒','0','新任务中止，从这里重新计时。'],['125 秒','0','只过了 59 秒，仍不满足条件。'],['126 秒','0','等满 60 秒，可以进入下一步检查。']
        ]:[
          ['Time','Active','Event'],['1 → 3 s','1 → 2','Claude Code starts, then Codex joins.'],['4 s','1','Claude Code stops. Codex is still busy.'],['5 s','0','Codex finishes. The countdown starts.'],['64 s','1','59 seconds in, a new Claude Code task cancels the wait.'],['66 s','0','The new task is interrupted. A fresh countdown starts.'],['125 s','0','Only 59 seconds have passed. Keep waiting.'],['126 s','0','The full minute has elapsed. Proceed to the final checks.']
        ])],
        [t('When can macOS receive a sleep request?', '什么条件下会请求睡眠？'), t(
          'The policy test covers 36 combinations of lid state (open, closed or unknown), completion, restored settings and 0, 1 or 2 active tasks. Only confirmed completion, restored settings, zero active tasks and a closed lid pass together. The app also rechecks desktop signals. An unreadable enabled app can prevent an explicit sleep request.',
          '策略测试覆盖 36 种组合。盖板有开、合、未知三种状态，任务结束与设置恢复各有两种结果，活动任务数为 0、1 或 2。只有确认结束、已恢复设置、任务归零、盖板关闭同时成立才通过。应用还会复查桌面客户端信号，已启用的客户端无法读取时可能不会发出睡眠请求。')],
        [t('One plugged-in MacBook took 69 seconds','一次充电时的实测用了 69 秒'),t(
          'In one closed-lid run with Grok Bot, Gemini and Doubao, only Doubao was still active when the display turned off. macOS recorded sleep 69 seconds after LidBrew confirmed the last task ended. This observation does not establish a fixed delay or prove all three clients work through display-off on battery.',
          '一次充电时的合盖测试涉及 Grok Bot、Gemini 和豆包，系统记录熄屏时只有豆包仍在运行。LidBrew 确认最后一项结束后 69 秒，系统记录进入睡眠。这个数字只描述这一次，不能据此推断三款客户端都能在电池供电、熄屏后可靠跟踪。')],
        [t('Reproduce the policy test','复现策略测试'),t('From the linked source snapshot on a Mac with the Swift compiler, run these commands in the project folder.','在安装 Swift 编译器的 Mac 上，使用下方链接对应的源码版本，在项目根目录执行。')+
          '<pre><code>mkdir -p build\nswiftc Protection.swift Clients.swift Integration.swift Checks.swift -o build/sleep-checks\nbuild/sleep-checks</code></pre>'],
        [t('Verify a real run separately','如何单独验证真机睡眠'),list([
          t('Turn off Stay online. Record power source, app and OS versions. Start two short tasks and verify both appear. Lock and close only after LidBrew says it is safe.','关闭「随时在线」，记录电源、应用与系统版本。启动两个短任务，确认均已列出，等到「可以合盖了」再锁屏合盖。'),
          t('After reopening, compare the last end time in History with the system sleep entry from <code>pmset -g log</code>. A display-off event or a request alone cannot confirm sleep. Keep raw logs private.','开盖后，对照任务历史中的最后结束时间和 <code>pmset -g log</code> 的系统睡眠记录。仅有熄屏或请求记录无法证明已经睡眠。请勿公开完整日志。'),
          t('Repeat with the lid open. Expect settings to return to normal without an explicit sleep request. Normal idle sleep can still occur.','再开盖运行一轮作对照。预期只恢复设置，不主动请求睡眠。系统仍可能按原有设置自行睡眠。')
        ])]
      ],
      refs:[source('Checks','L60-L103'),source('Protection','L137-L147'),source('main','L551-L575'),source('main','L610-L638')]
    },
    {
      path:'guides/claude-code/', label:'Claude Code',
      title:t('Keep Claude Code running with your MacBook closed','MacBook 合盖后，怎么让 Claude Code 继续运行？'),
      teaser:t('Connect local hooks and check your first task.','连接本地事件，重启客户端，验证第一项任务。'),
      description:t('Connect Claude Code hooks to LidBrew, restart the client and check that tasks appear before you close your MacBook. Choose when to restore sleep.',
                    'MacBook 合盖后怎样让 Claude Code 继续工作？跟着步骤连接本地钩子、重启客户端、核对任务，再选择接电待命或等最后一项任务结束后恢复睡眠。'),
      intro:t('Connect Claude Code once, restart it and check that a new prompt appears in LidBrew. Connecting task events and authorizing closed-lid use are separate steps.','先连接 Claude Code，重启客户端，再发起一项新任务确认识别。任务连接负责识别工作，合盖授权负责让 Mac 保持唤醒。'),
      sections:[
        [t('Connect and verify','连接并验证'),list([
          t('Move LidBrew to Applications first. Open <b>Settings &amp; History → Permissions &amp; connections → Claude Code</b> and choose <b>Connect</b>.','先将 LidBrew 放进「应用程序」。在「设置与任务历史 → 权限与连接 → Claude Code」点「连接」。'),
          t('Restart Claude Code. Leave LidBrew in Automatic mode and send a fresh prompt. Check for a Claude Code task, then verify its end in History.','重启 Claude Code，保留 LidBrew 的自动守护。发送一条新指令，确认任务列表出现 Claude Code，结束后再查看历史。'),
          closed,t('Start the task you want to leave running.','发起要继续运行的任务。')+ ' '+ confirm])],
        [t('What the hook sees','连接会写入什么？'),t(
          'LidBrew adds hooks to <code>~/.claude/settings.json</code>. A prompt starts tracking, tool results signal progress, and a stop or interruption ends tracking. The local event file stores the session ID, event type and time. An end event does not prove the code passed its tests.',
          'LidBrew 会向 <code>~/.claude/settings.json</code> 添加钩子。收到指令时开始跟踪，工具返回时更新进度，停止或中断时结束。事件文件只保存会话标识、事件类型和时间。任务结束不代表代码已通过测试。')],
        [t('No task after restart?', '重启后仍没有任务？'),t(
          'A job running entirely on a remote machine may emit no local hook. If the app moved, reconnect it from its permanent location and restart Claude Code. Before moving or uninstalling LidBrew, choose <b>Disconnect</b> in the same settings.',
          '完全在远端运行的任务可能没有本地事件。如果移动过应用，请从固定位置重新连接，再重启 Claude Code。以后移动或卸载 LidBrew 前，先在同一设置中选择「断开」。')+'<p>'+timer+'</p>'],
        done
      ],
      refs:[source('Integration','L5-L27'),source('Settings','L98-L115')]
    },
    {
      path:'compatibility/',label:t('Compatibility','兼容性'),
      title:t('Which AI tasks can LidBrew track on a Mac?', 'LidBrew 能跟踪哪些 Mac 上的 AI 任务？'),
      teaser:t('Compare six clients, required permissions and limits.','对照六款客户端的识别方式与限制。'),
      intro:t('Codex works directly. Claude Code and Antigravity use local hooks. Gemini, Doubao and Grok Bot for Mac are experimental. Check tracking before closing the lid.','Codex 可直接识别。Claude Code 和 Antigravity 需要连接。Gemini、豆包与 Grok Bot 的 Mac 桌面版仍在实验中，合盖前请确认实际识别结果。'),
      sections:[
        [t('What LidBrew reads','各客户端的识别方式'),t('This is a review of LidBrew 2.5.2 detection logic. Individual client versions and power conditions have not all been tested on hardware.','下表按 LidBrew 2.5.2 的识别逻辑整理。各客户端版本与供电条件尚未逐项完成真机验证。')+table(zh?[
          ['客户端','如何开启','本机信号'],['Codex','直接识别','本地会话的开始、完成与中止事件。'],['Claude Code','连接后重启','指令提交、工具调用与停止事件。'],['Antigravity','连接后重启','本地钩子记录的会话事件。'],['Gemini','实验性，单独开启','诊断日志中的请求和响应结束事件。'],['豆包','实验性，单独开启','前端日志中同一会话的开始和结束。'],['Grok Bot','实验性，单独开启','本地消息缓存中的请求和对应文字回复。']
        ]:[
          ['Client','Setup','Local signal'],['Codex','Direct','Session start, completion and interruption.'],['Claude Code','Connect, restart','Prompt, tool and stop events.'],['Antigravity','Connect, restart','Session events via local hooks.'],['Gemini','Experimental · opt in','Request and stream-end events in diagnostics.'],['Doubao','Experimental · opt in','Start and end events matched by session in frontend logs.'],['Grok Bot','Experimental · opt in','Requests matched to text replies in the local message cache.']
        ])],
        [t('Will display-off break tracking?', '熄屏后还能跟踪吗？'),t(
          'The three experimental readers use local logs or caches without needing a visible window. In <b>Settings &amp; History → Apps</b>, enable each client and check for <b>Generating</b>. Each app counts once, even with multiple chats. Three consecutive idle or exited samples end desktop tracking.',
          '三个实验性客户端通过本地日志或缓存识别，无需窗口一直可见。在「设置与任务历史 → 客户端」分别开启，确认显示「生成中」。每个应用最多计一项，即使同时有多个对话。连续三次采样均为空闲或退出后，结束桌面端跟踪。')],
        [t('When to use a timer','什么时候改用定时守护？'),t(
          'Client updates, delayed writes, cancellations or non-text replies can leave a task unrecognized. An unreadable enabled app can prevent a sleep request. Logs may contain chat text. Matching stays local and LidBrew does not store or upload that text.',
          '客户端升级、缓存延迟、取消任务或非文字回复都可能影响识别。无法读取已启用的应用时，LidBrew 可能不会请求睡眠。日志可能含对话正文，匹配在本机完成，LidBrew 不保存或上传正文。')+'<p>'+timer+'</p>'],
        [t('Power and temperature','供电与温度'),t(
          'Stay online is on by default. Turn it off for sleep after tasks finish. Unlimited defaults to adapter power only. If battery use is enabled, protection stops at 20% charge. With tracking enabled, 30 minutes without detected progress can end Unlimited protection. The default sensor cutoff is 85 °C where available. Intel Macs use the system thermal state.',
          '「随时在线」默认开启。如需任务结束后睡眠，请关闭该选项。不限时默认仅充电时运行。允许使用电池时，电量降至 20% 停止守护。不限时且开启跟踪时，连续 30 分钟未检测到进展会停止守护。可读取温度时默认上限为 85°C，Intel Mac 使用系统过热保护。')]
      ],
      refs:[source('Clients','L1'),source('Integration','L5'),source('Protection','L117-L147')]
    },
    caffeinateGuide(t, source, closed, confirm, list)
  ];
}
