// The examples and the comparison work without scripts. The calculator only formats digits.
export function caffeinateGuide(t, source, closed, confirm, list) {
  const field = (id, label, value) =>
    '<label for="'+id+'">'+label+'</label><input id="'+id+'" type="text" inputmode="numeric" value="'+value+'" autocomplete="off" spellcheck="false">';
  const builder = `
    <div class="brew" id="builder" hidden>
      <fieldset>
        <legend>${t('When should it stop?', '什么时候结束防睡眠？')}</legend>
        <div class="brewChoice">
          <label><input name="stop" type="radio" value="time" checked>${t('After a timer','定时结束')}</label>
          <label><input name="stop" type="radio" value="pid">${t('When a process exits','进程退出时')}</label>
        </div>
      </fieldset>
      <div class="brewField" id="timeField">${field('minutes',t('Minutes (1–1440)','分钟数（1–1440）'),'30')}</div>
      <div class="brewField" id="pidField" hidden>${field('pid',t('PID from Activity Monitor','「活动监视器」中的 PID'),'')}</div>
      <div class="command">
        <output id="command" for="minutes pid" aria-live="polite"></output>
        <button class="dark small" id="copyCommand" type="button">${t('Copy','复制')}</button>
      </div>
      <div class="brewNote" role="status"></div>
    </div>`;
  return {
    path:'guides/caffeinate/', label:t('caffeinate','caffeinate 命令'),
    title:t('Does caffeinate work with the MacBook lid closed?', 'MacBook 合盖后，caffeinate 还管用吗？'),
    reviewed:t('Source reviewed Jan 1, 2027','源码核对于 2027 年 1 月 1 日'),
    description:t('Generate a Mac caffeinate command for a timer or process ID. See why idle sleep and lid sleep differ and how to wait for both Codex and Claude Code.',
                  'Mac 开盖防睡眠，用时长或进程编号生成 caffeinate 命令，无需安装。了解为什么合盖后仍可能睡眠，以及怎样等 Codex 和 Claude Code 都结束再睡。'),
    teaser:t('Build a Mac sleep timer or follow a process. No install needed.','开盖防睡眠，按时间或进程生成命令，无需安装。'),
    intro:t('With the lid open, caffeinate -i prevents idle sleep and lets the display turn off. Closing the lid can still put your MacBook to sleep.','开盖时，caffeinate -i 能阻止 Mac 因闲置而睡眠，屏幕仍可熄灭。合上 MacBook 后，电脑仍可能睡眠。'),
    sections:[
      [t('Build a caffeinate command','生成一条开盖防睡眠命令'),
       t('For 30 minutes, run <code>caffeinate -i -t 1800</code> in Terminal. The timer uses seconds. Keep that Terminal session open. Press Control-C to stop early.',
         '想让 Mac 半小时不睡，在「终端」运行 <code>caffeinate -i -t 1800</code>。计时单位是秒。请保留这个终端窗口，按 Control-C 可提前结束。')+builder+
       '<p>'+t('This page cannot see your processes or run commands. When time runs out, your usual sleep settings apply. Other apps may still keep your Mac awake.',
        '网页无法读取你的进程，也不会执行命令。倒计时结束后，Mac 按原有设置决定何时睡眠。')+'</p>'],
      [t('One build, one process, or several AI tasks?', '只跑一次编译，还是同时跑几个 AI 任务？'),
       list([
         t('<b>Starting a build?</b> Use <code>caffeinate -i make</code> in a project you trust. The sleep assertion ends when make exits.',
           '<b>正要编译</b>　在可信的项目中运行 <code>caffeinate -i make</code>，make 退出时就会解除防睡眠。'),
         t('<b>Already running?</b> Find the process ID in Activity Monitor. In <code>caffeinate -i -w 1234</code>, replace 1234 with that PID. The wait ends when the process exits.',
           '<b>进程已经启动</b>　在「活动监视器」找到进程编号，把 <code>caffeinate -i -w 1234</code> 中的 1234 换成实际 PID。该进程退出时解除防睡眠。'),
         t('<b>Codex finishes, Claude Code keeps testing.</b> The first PID may exit too soon. An app that stays open between prompts can keep the Mac awake too long. To stop after both tasks end, track the tasks themselves.',
           '<b>Codex 写完了，Claude Code 还在跑测试</b>　只跟第一个进程可能停得太早。跟着一个一直开着的客户端，又可能停得太晚。想等两项都结束，需要看任务状态。')
       ])],
      [t('Close the lid and let your Mac sleep after the last task','合盖继续跑，最后一项任务结束后再睡'),
       list([t('In LidBrew, leave <b>Automatic</b> on and turn <b>Stay online</b> off. The default keeps your Mac available between tasks while plugged in.',
               '在 LidBrew 保留「自动守护」，关闭默认开启的「随时在线」。否则接电时，任务结束后 Mac 仍会待命。'),
             closed,
             t('Check <a href="../codex/">local Codex sessions</a> and <a href="../claude-code/">connect Claude Code</a> if needed. ',
               '确认<a href="../codex/">本地 Codex 会话</a>已识别，需要时先<a href="../claude-code/">连接 Claude Code</a>。')+confirm,
             t('After the last tracked task ends or stops, LidBrew waits <a href="../../tests/sleep/">60 seconds</a>. New work cancels the countdown. With the lid open it restores normal settings. With the lid closed it also requests sleep if the final checks pass.',
               '最后一项跟踪任务完成或中止后，LidBrew <a href="../../tests/sleep/">等待 60 秒</a>。新任务会取消倒计时。开盖时只恢复原有设置，仍合盖且复查通过时还会请求系统睡眠。')])+
        '<p>'+t('A job running entirely on a server may have no local task to track. Check where the job runs and whether it needs the connection to your Mac.',
                 '如果任务完全在服务器运行，本机可能没有可跟踪的事件。先确认任务在哪台机器上执行，以及它是否依赖 Mac 持续连接。')+'</p>']
    ],
    refs:[t('macOS Terminal','macOS 终端')+' <code>man caffeinate</code>',source('main','L434-L461'),source('Protection','L137-L147')]
  };
}
