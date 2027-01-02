<p align="center"><strong>English</strong> · <a href="README.zh-CN.md">简体中文</a></p>

<p align="center">
  <img src="Assets/LidBrew.png" width="132" alt="LidBrew logo, a winking face in amber glasses with a mint coffee cup">
</p>

<h1 align="center">LidBrew</h1>

<h3 align="center">Your agents need coffee. You need sleep.</h3>

<p align="center">
  <a href="https://montaneh.github.io/lidbrew-site/">Website</a> · <a href="https://lidbrew-downloads.sedanhmt.workers.dev/github/en/LidBrew-2.5.2-universal.dmg">Download DMG · 2.5.2</a> · <a href="#build-from-source">Build from source</a> · <a href="#first-run">First run</a> · <a href="#faq">FAQ</a>
</p>

LidBrew is a macOS menu bar app that keeps local AI tasks running when you close your MacBook. Let Codex and Claude Code work while you sleep, or pick up the same Codex thread on your phone.

## Close the lid. Keep going on your phone.

Heading out mid-task? Leave your Mac on the desk. Open the same Codex thread on your phone and ask it to rerun that one failing test. Same Mac, same project, right where you left off.

Codex provides remote access. LidBrew’s **Stay online** setting is on by default and keeps your Mac awake between tasks while plugged in. [Try it before you leave](#stay-online)

<p align="center">
  <img src="website/overnight.webp" width="640" alt="Before LidBrew, you stay up watching a task run. With LidBrew, you sleep while your agent keeps working on a closed MacBook.">
</p>

**Want your Mac to sleep when the work is done?**

With **Stay online** off, LidBrew waits **60 seconds** after the last tracked task finishes or stops.

- **Lid closed** → LidBrew restores your sleep settings and asks macOS to sleep.
- **Lid open** → It restores your sleep settings and leaves you to keep working.
- **Another task starts during the countdown** → It cancels the countdown and keeps your Mac awake.

<p align="center">
  <img src="Assets/Previews/home.png" width="47%" alt="Stay online in light mode, plugged in with no tasks">
  <img src="Assets/Previews/active.png" width="47%" alt="Stay online in dark mode, tracking two AI tasks on battery">
</p>

[Codex](https://montaneh.github.io/lidbrew-site/guides/codex/) · [Claude Code](https://montaneh.github.io/lidbrew-site/guides/claude-code/) · [Compatibility](https://montaneh.github.io/lidbrew-site/compatibility/) · [Sleep test](https://montaneh.github.io/lidbrew-site/tests/sleep/) · [Release notes](RELEASES.md)

> [!IMPORTANT]
> Keep your MacBook on a hard, well-ventilated surface. **Never pack it while it’s running.** Save your work, choose **… → Sleep Now**, and confirm your Mac is asleep before packing. LidBrew can’t detect a bag. Locking the screen or turning off the display leaves protection active.

**Do I need an app?** For 30 minutes of idle sleep prevention with the lid open, run `caffeinate -i -t 1800` in Terminal. [Build a command for your timer or process](https://montaneh.github.io/lidbrew-site/guides/caffeinate/). For closed-lid work, LidBrew can follow local tasks across Codex and Claude Code even when the apps stay open.

## Install

**macOS 14 or later · Native on Apple silicon and Intel.** Choose one of the two methods below.

**Already using LidBrew 2.4.1 or later?** Click the coffee cup in the menu bar and choose **Check for Updates…**. If the update is waiting, finish your tasks, open the lid and click **Stop**.

### Download the DMG

1. [Download LidBrew 2.5.2 for Mac](https://lidbrew-downloads.sedanhmt.workers.dev/github/en/LidBrew-2.5.2-universal.dmg) ([alternative download](https://montaneh.github.io/lidbrew-site/LidBrew-2.5.2-universal.dmg) · [SHA-256](https://montaneh.github.io/lidbrew-site/SHA256.txt)).
2. Open the DMG, drag LidBrew to Applications, then launch it from there.

No Terminal or developer tools required. This build is locally signed and not notarized by Apple. macOS may block it.

### Build from source

You'll need macOS 14 or later, Git and the Swift compiler. These instructions build the app from source on your Mac.

If you don't have the Xcode Command Line Tools, run `xcode-select --install` in Terminal and finish the installation first.

```sh
git clone https://github.com/montaneh/lidbrew.git
cd lidbrew
./build.sh
open build/LidBrew.app
```

The first build downloads Sparkle 2.11.1 and checks its SHA-256 hash. The script creates a locally signed universal app at `build/LidBrew.app`. No Apple Developer account is required. Move the app to its permanent location before connecting Claude Code or Antigravity.

### Windows and updates

- **Close the last window** to choose **Keep Running in Background** or **Stop Protection and Quit**. Select **Remember my choice** to skip future prompts. Reopen from the menu bar coffee cup to restore the Dock icon.
- **Change your choice** under **Settings & History → Startup & updates → When closing the last window**. Select **Ask Every Time** to restore the prompt.
- **Open at login and automatic updates** are optional under **Startup & updates**. Versions before 2.4.1 need one manual upgrade. If you customize the app, rebuild from source to keep your changes.
- **Language** follows macOS by default. Use **…** to switch between English and Simplified Chinese.

## First run

**Prefer to start LidBrew first?** Automatic mode is on by default. Keep the menu bar app running. Closed-lid use needs administrator approval. Open **Settings & History → Apps** to choose sources.

- **Antigravity** — Connect, then restart the client. LidBrew registers [hooks](https://antigravity.google/docs/hooks/?tab=ide) in `~/.gemini/config/hooks.json` and stores only conversation IDs, event types and times. Disconnect before moving or uninstalling LidBrew.
- **Grok Bot, Gemini and Doubao for Mac (experimental)** — Enable each app under Apps. No visible window or Accessibility access is needed. LidBrew matches Gemini diagnostic stream events, Doubao frontend session events and Grok Bot requests and text replies in its local message cache. Files can contain chat text. Only status, timestamps and identifiers are used for local matching. No chat text is saved or uploaded. Each app counts once.

Initial detection looks back about 30 minutes. Client updates, delayed cache writes, cancellation, non-text replies and missing logs may delay or prevent detection. Verify Generating for every app before closing the lid. If detection fails, use Manual with a timer and tracking off.

Three consecutive idle or exited samples end desktop tracking. If an enabled app is unreadable, LidBrew restores sleep settings without explicitly requesting sleep when protection ends. An unchanged activity state does not reset the 30-minute inactivity safeguard in Unlimited mode.

**Manual start** — Choose **Manual** on the main screen to set a time limit. Choose **Automatic** to return to the default. Switching to Manual ends idle standby but lets a protected task finish. Turn off **Track AI tasks** to start without an active task.

1. **Open LidBrew.** For your first session, plug in your Mac and leave Automatic on. Open-lid use needs no lid authorization.
2. **To work with the lid closed**, enable **Keep awake with lid closed** and complete the administrator approval.
3. **Start an AI task.** Codex sessions are detected directly. For Claude Code, connect it under **Permissions & connections** and restart the client first. In Manual mode, click **Start manually**.
4. **Wait for “Safe to close the lid.”** Check the tracked task count, lock your Mac with ⌃⌘Q, then close the lid.

Stopping protection does not cancel your AI tasks, but sleep can pause local work.

### Which settings should I use?

| Goal | Settings |
| --- | --- |
| Keep working until the agents finish | Turn off **Stay online** and keep task tracking on. |
| Continue a Codex task from my phone | Plug in, turn on **Automatic → Stay online**, and set up remote access in Codex. |
| Stay awake for up to four hours | Choose **4 hr** with tracking on. The session ends early if tasks finish, or at the time limit even if they're still running. |
| Let the display go dark while the lid stays open | Turn off **Keep awake with lid closed**. No lid authorization is needed. |
| Run on battery | Turn off **Power adapter only**. LidBrew stops keeping your Mac awake at 20% charge. |
| Run a download, build or untracked job | Turn off **Track AI tasks** and choose 1, 4, 8 or 12 hours. With **Unlimited**, remember to stop manually. |

## Automatic mode

To use manual mode only, disable **Keep awake automatically when AI tasks start** under **Settings & History**. Leave LidBrew running so it can detect active sessions and new tasks.

**Keep awake with lid closed** is always visible in the main window. One-time administrator approval turns it on by default. Automatic mode remembers your choice. If you turned it off before updating, it stays off.

Keep the lid open while you switch. In both Automatic and Manual modes, switching leaves task tracking and the current timer intact. When the switch is off, protection continues with the lid open. Wait for **Safe to close the lid** before closing it.

Automatic mode uses the power preference for **Unlimited**. On launch, Unlimited defaults to adapter power only. Stopping manually prevents the same task from immediately restarting a session. Quitting LidBrew ends automatic monitoring.

### Stay online

[Try the two switches on the website](https://montaneh.github.io/lidbrew-site/#stay-online)

**How do I continue a Codex task from my phone with the lid closed?**

1. Plug in your Mac and keep it online. Set up remote access in Codex. With the lid open, select this Mac on your phone and open an existing thread. Put a harmless phrase in a test file that exists only in that Mac’s project folder.
2. In LidBrew, enable **Automatic → Stay online** and closed-lid protection. Approve the setup if prompted. Wait for **Safe to close the lid**, lock with ⌃⌘Q, and close the lid. Leave the Mac on a hard, well-ventilated surface.
3. From the same thread on your phone, ask Codex to read the phrase in the test file. Check that it matches what you wrote on the Mac.

> **Tested on power · LidBrew 2.6.0 preview**<br>
> We used one active Codex thread on a plugged-in MacBook. With the lid open, with the screen locked and off, and with the lid closed, requests from the phone all read a test marker stored only on that Mac. In the closed-lid run, the Mac read the marker at 15:11:01. The display stayed off until 15:11:22.<br>
> We haven’t repeated this test on the public 2.5.2 release, on battery, or after a long idle period.

By default, your Mac stays awake between tasks while plugged in. Leave this on if you want to follow up from your phone.

| Stay online | Power adapter only | When your Mac stays awake |
| --- | --- | --- |
| On | On (default) | Whenever plugged in, even at full charge. Unplugging ends protection. |
| On | Off | Even between tasks, including on battery down to 20%. |
| Off | On | Only for tasks while plugged in. |
| Off | Off | Only for tasks, including on battery down to 20%. |

**Power adapter only** resets to on each time you launch LidBrew. **Stop** or **Sleep Now** pauses standby. To resume, reconnect power or toggle **Stay online** off and on. Temperature, power and task safety checks still apply.

**Will LidBrew wake me if an agent gets stuck?** No. In Automatic or Unlimited mode, if tasks are active but LidBrew detects no progress across them for 30 minutes, it releases protection so your Mac can sleep. Progress from another agent can mask a stalled task. Optional Mac notifications cover task endings. There’s no stall alarm or phone alert.

If you lose the connection, check the Mac’s network and make sure Codex is still running. If the Mac is asleep, wake it first. LidBrew can’t wake it remotely or restore a lost connection.

### Temperature, notifications and history

- **Temperature** — The menu bar shows the highest available chip sensor reading. The default cutoff is 85 °C, adjustable from 60 to 95 °C. Readings may be unavailable on some Mac models or macOS versions. Intel Macs use the system thermal state without a chip temperature reading.
- **Notifications** — Turn on **Notify when a task ends** and grant notification permission in macOS.
- **History** — See the last 100 tracked tasks, including source, outcome, start and end times, and duration.

## Power shortcuts

Click the LidBrew menu bar icon or open **…** in the main window.

- **Turn Display Off Now** turns off the display and leaves existing protection unchanged. Without protection, normal sleep settings still apply.
- **Sleep Now** ends protection, verifies that system sleep is allowed and requests sleep without waiting for tasks to finish. Local tasks may pause.

## FAQ

### Why are all three desktop apps unavailable?

Check that the desktop app is running and enabled under Apps. Start a new conversation and check again.

### Why is Start manually dimmed?

Check the power status at the top of the window. If your Mac is on battery, plug it in or turn off **Power adapter only**.

### Why can't LidBrew find my task?

Make sure your agent is actively working. An open chat window alone doesn't count. Claude Code requires the local event connection. If you moved LidBrew, disconnect and reconnect Claude Code from the new location. For unsupported clients, turn off tracking and choose a time limit.

### What could tracking miss?

Tracking depends on local events or caches in supported apps. Other clients, remote tasks and detached processes may be invisible. **Check the task count before closing the lid.** If other local work must keep running, consider a fixed timer with tracking off. Keeping your Mac awake cannot prevent network outages, service timeouts or pauses for human input.

### Does Unlimited mean forever?

Power and thermal protections still apply. LidBrew releases its sleep restriction if you unplug while adapter-only mode is on, the battery runs low, power status is unknown, the temperature reaches your cutoff, or macOS reports serious or critical thermal pressure.

With Unlimited and tracking enabled, a tracking error or 30 minutes without recognizable progress also ends the session. A quiet, long-running task can look stalled. A loop that keeps producing output may look active.

### How can I tell if my Mac actually slept?

After reopening the lid, check the sleep and wake entries in Terminal.

```sh
pmset -g log | grep -E 'Entering Sleep state|Wake from' | tail -10
```

`SleepDisabled = 0` means sleep is allowed. The power log shows whether it happened. LidBrew doesn't explicitly request sleep after a manual stop, a timeout, a safety cutoff or an inconclusive lid check.

## Permissions and privacy

<details>
<summary>What does task tracking read and store?</summary>

- **Codex** — LidBrew looks for rollout logs updated in the last 24 hours under `~/.codex/sessions`. It reads new events incrementally and discovers new sessions. Detection depends on the local log format.
- **Claude Code** — Connecting merges [Claude Code hooks](https://code.claude.com/docs/en/hooks) into `~/.claude/settings.json`. Event files under `~/Library/Application Support/LidBrew/Events` contain only session IDs, event types and timestamps. Disconnecting removes the integration and leaves existing records in place.
- LidBrew processes events locally. It doesn't upload or keep separate copies of conversations or tool inputs. The history view retains 100 records. Event files are stored separately.

</details>

<details>
<summary>Why does closed-lid mode require administrator approval?</summary>

Open-lid mode uses `caffeinate -i` to prevent idle sleep. Closed-lid mode temporarily disables system-wide sleep with `pmset -a disablesleep 1` and restores it to 0 when the session ends. LidBrew refuses to take over if sleep is already disabled. Avoid running other utilities that change this setting at the same time.

You can approve manual sessions individually. Optional one-time authorization installs a root-owned helper in `/Library/PrivilegedHelperTools` and a user-specific rule under `/private/etc/sudoers.d`. **Other programs running under your account can invoke this fixed helper without a password.** The rule does not grant general administrator access.

The helper checks the app process, session marker and power source. In Unlimited mode it attempts to restore sleep settings after approximately 60 seconds without an app heartbeat. If an update changes the helper, revoke and set up authorization again.

</details>

<details>
<summary>How do I uninstall LidBrew or recover after a crash?</summary>

Choose **Uninstall LidBrew** at the bottom of Settings and confirm. The app stops protection, unregisters login startup, revokes its lid helper, removes its client hooks, local event history and preferences, and moves itself to Trash. Administrator approval may be required. AI apps and chats are left in place.

If the Mac lost power or the helper was forcibly terminated, check `SleepDisabled` with `pmset -g`. Only if you confirm that LidBrew left it at 1, run `sudo pmset -a disablesleep 0` and check again.

</details>

## Development and testing

Run these commands from the repository root.

```sh
./build.sh
swiftc Protection.swift Clients.swift Integration.swift Checks.swift -o build/checks
build/checks
bash test.sh
bash integration-test.sh
```

`test.sh` simulates power and watchdog behavior. `integration-test.sh` briefly prevents idle sleep and uses simulated lid readings and sleep calls. It won't put your Mac to sleep. For a physical test, save other work, run a short task and check the power log after reopening the lid.

## License

The source code is available under the [MIT License](LICENSE). The portrait, logo, icons, illustrations and other artwork are excluded. See [artwork and brand assets](ASSETS.md).
