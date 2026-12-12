# <img src="docs/media/cat.png" width="38" alt=""> Neko Voice

<details name="neko-language" lang="zh-CN">
<summary><strong>简体中文</strong></summary>

<strong id="guide-zh">让 Codex 听见你的语气，也听见话里的情感。</strong> &nbsp; <a href="#user-content-guide-en">English</a>

按住说话，松开就把这一段原声放到草稿末尾。可以先写字，也可以连录几段，最后自己点发送。

## 复制这段提示词，发给 Codex 或 ChatGPT

```text
请帮我在 Mac 上安装并配置 Neko Voice。
从 https://github.com/DHCFE/neko-voice/releases/latest
下载 Neko-Voice-macOS.zip，用同版 SHA256SUMS 校验，
解压后按 AGENTS.md 安装并自检。
安装后请告诉我快捷键和两种录音键的用法。
优先用 Computer Use 为 Neko Voice 设置麦克风和辅助功能，需要确认时问我。请勿代发消息。若无法操作我的 Mac，请分步指导我。
```

[**打开官网，一键复制**](https://dhcfe.github.io/neko-voice/?lang=zh)　·　[试玩录音机](https://dhcfe.github.io/neko-voice/?lang=zh#demo)　·　[手动下载](https://github.com/DHCFE/neko-voice/releases/latest/download/Neko-Voice-macOS.zip)　·　[部署说明](AGENTS.md)　·　[参与贡献](CONTRIBUTING.md)

## 同一句话，两种语气

在播放器里打开声音，听第二遍「四十五分钟」前的停顿。第一次，演示里的 Codex 直接改了计时器。第二次，它先问「要不先试一轮？」

https://github.com/user-attachments/assets/67bdf0ac-0fab-419e-b39d-6cfab01fda39

[**双语字幕版 · 46 秒**](https://dhcfe.github.io/neko-voice/?lang=zh#film) · [下载中文 MP4](https://dhcfe.github.io/neko-voice/media/neko-voice-zh.mp4?v=6) · [下载英文 MP4](https://dhcfe.github.io/neko-voice/media/neko-voice-en.mp4?v=6)

短片演示的是旧版。从 1.5 起，所有录音入口都只把原声加入草稿，最后由你点发送。

<sub>AI 配乐《马林巴流行》 · Gemini TTS 合成配音 · Codex 回复为情境演示。网页试玩的声音只在当前浏览器里回放。</sub>

## 说一句，还是多录几段？

保持 Codex 本地对话在前台。输入框里可以已有文字，也可以在两段录音之间继续打字。

| 入口 | 操作 | 说完以后 |
| --- | --- | --- |
| **Control + 空格** | 按住说话，松开结束 | 每段追加到草稿末尾，自己点发送 |
| <img src="docs/media/green.png" width="40" alt=""> **绿色麦克风** | 轻点或按住 | **只填入**。可连录多段，自己点发送 |
| <img src="docs/media/cat.png" width="40" alt=""> **小猫录音机** | 轻点或按住 | **只填入**。每段追加一个编号，最后自己点发送 |

轻点开始录音后，再点一次或停顿约两秒结束。按住录音时松开结束。按 **Esc** 取消当前这段。拖动图标可移动位置。

<details>
<summary>看看第一次打开时的设置窗口</summary>

<img src="docs/media/guide.png" width="472" alt="快捷键与两种图标的设置示例，图中选择了小猫录音机">

</details>

右键桌面图标可切换外观、检查更新或打开设置。轻点模式会根据音量判断停顿，嘈杂环境建议按住。输入框里显示的是原声编号。想试听或要逐字稿时，可以说「打开原声听写」。面板里按住松开或点「停止」即可填入。想先听一遍，录音时点「试听」，确认后点「填入」。勾选逐字稿后，发送并由 Codex 取回录音后可收到文字。

macOS 助手 1.5.0 · Codex 插件 6.5.0 · MIT

## 连续录几段

- **想一起发**，按住小猫或绿色麦克风说第一段，松开后可以立刻再按住说第二段。也可以每段都用轻点模式。等输入框里的编号齐了，再加文字或点发送。插件按消息中不同编号出现的顺序取回各段，遇到失效的编号仍会继续处理后面几段。
- **想逐条发**，每段录完后自己点一次发送，再按快捷键或图标录下一段。Esc 只取消正在录的这一段。
- **已经写过字**，录音编号会自动追加到末尾。就算光标在中间、选中了部分文字或两段之间改过草稿，也会保留原文。
- **最多同时暂存 10 段**，每段各有 10 分钟有效期。录完尽快发送。满额时会提示先处理已有录音，不会挤掉第一段。不要在录制或发送中切换对话。

## 第一次使用

1. 在 Mac 打开支持本地插件的 Codex 桌面应用，解压项目，双击 **install.command**。保留解压出来的完整目录结构。终端里也可以在项目根目录执行 `bash install.command`。
2. 选小猫或绿色麦克风。AI 安装时优先用 Computer Use，经你确认后只为 Neko Voice 设置麦克风和辅助功能。没有这项工具时，自己点「允许麦克风」和「去设置辅助功能」。Touch ID 或系统密码由你本人验证。无需屏幕录制和输入监控。
3. 点 **前往 Codex**，开一个空白新对话。按住小猫或绿色麦克风，看到波形后说一句「请告诉我刚才说的数字，三五七」，松开鼠标，检查输入框里的编号后手动发送。看回复是否听对。请在这个测试里避免使用私人信息。

如果你已用上方提示词安装，直接打开新对话试录即可。无需额外 API Key 或第三方转写服务。

### 使用条件

- macOS 13 或更新版本，当前用户已登录支持本地 MCP 插件和音频输入的 Codex 桌面版。应用标识为 `com.openai.codex`，部分版本显示名为 ChatGPT。适用于本机对话。浏览器、远程环境、Windows 和 Linux 暂不支持。仅在 Apple Silicon 上实测。
- 首次编译需要 Xcode 或 Apple 命令行工具。安装器提示缺少工具时，运行 `xcode-select --install`，按系统提示装完后重新运行安装器。
- 优先使用桌面应用自带的 Node.js 18+ 和 Codex CLI，缺少时才使用系统里的版本。应用放在系统或用户的「应用程序」目录。无需 sudo。这里分发的是源码和本机编译脚本，未做 Apple 公证。若系统阻止打开，请先核实来源，不要关闭系统保护。
- 新安装的助手在 `~/Applications/Neko Voice.app`。插件副本在 `~/Library/Application Support/Neko Voice/marketplace`，移走下载的压缩包不会影响使用。已注册旧源码目录的用户继续使用原目录，请保留它。安装器不会自动更改登录项。如需登录时启动，可自行在系统设置的登录项里添加助手。

## 两个键就能说话

原声只在 Codex 位于前台时注册快捷键。默认 **Control + 空格**。在其他应用中，系统原有的快捷键照常使用。原声不会改动 macOS 的输入法配置。若想在 Codex 里继续用 Control + 空格切换输入法，双击 `~/Applications/Neko Voice.app`，在窗口右上角 **⋯** 菜单里改用 **Option + 空格**。原来的 **Control + Shift + 空格** 也可选。

如果系统拒绝注册首选组合，助手会尝试备用的双键组合并显示提示。系统可能先响应已经设置的输入法快捷键。若按键只出现输入法菜单，请改选 Option + 空格。切换组合时不需要重启 Codex。

## 找不到图标，或听不到录音

双击 **check.command** 或执行 `bash install.command --check`。自检只检查签名、插件、新进程启动、本机连接和权限状态，不启动麦克风、读取用户录音或发送消息。退出码 0 表示基础检查通过，2 表示等待授权或快捷键冲突，1 表示检查失败。它无法判断已经打开的某一条对话是否更新。

若提示「没找到输入框」，请将 Codex 对话放到前台，执行 `bash check.command --composer`。助手会请求 Codex 加载辅助功能界面。如果暂时只有窗口外框，助手会等几秒再确认。它不会修改系统授权、填入文字或发送消息。

输入框看似空白却提示「已有草稿」时，保持 Codex 对话在前台，用 `bash check.command --empty` 核对空框识别。此检查会在本机判断输入框是否为空，不输出输入内容，不写入或发送。

| 遇到的情况 | 如何处理 |
| --- | --- |
| 菜单栏没有图标 | 双击 `~/Applications/Neko Voice.app`。已运行时重新打开可显示设置。权限不齐时，在 Codex 按快捷键也可继续设置。 |
| 辅助功能列表没有原声 | 在原声窗口点「在访达中显示此版本」，用系统设置里的加号添加当前程序。如果升级后开关已开、自检仍显示「待允许」，核实路径后在「隐私与安全性 → 辅助功能」中选中旧 Neko Voice，点「−」，再用「＋」添加 `~/Applications/Neko Voice.app`。仅移除本应用的旧条目。 |
| 权限已允许但旧对话报过期 | 先保持助手运行。新版技能支持在旧工具不可用时通过内置接收器补读。若旧对话未加载技能，打开新对话，尽快把还未取走的原编号复制过去。确认读取过的编号不能重放。 |
| 没出现波形 | 确保 Codex 在最前面、助手已启动，检查是否有快捷键冲突。 |
| 找不到输入框 | 回到刚才的对话，收起弹窗或菜单，点浮条上的「重新填入」。提交前请核对草稿。 |
| 草稿中仍少了一段 | 右键图标查看「找回录音」。确认缺少编号且重试未成功时，仍可手动找回。 |
| 仍在用旧版插件 | 先开新对话，仍缺少新版工具时再重启 Codex。重启 Codex 和退出原声助手是不同操作。退出助手会清空它的内存。 |

## 录音去了哪里

- 快捷键仅在 Codex 前台注册。按住快捷键、按住或轻点悬浮按钮时启动麦克风，结束录音、取消或离开 Codex 时停止。单次最长 120 秒，达到上限自动取消。录音为 24 kHz 单声道 16 位 WAV。助手只暂存在内存，最多 10 条，10 分钟后失效。请在录完后的 10 分钟内发送，给模型留出取件时间。助手没有音频文件夹或网络监听端口。
- 聊天输入框显示「请听原声」和随机编号。编号是临时取件凭据，请勿分享。插件用当前用户的 Unix socket 取回录音。目录权限 0700，socket 权限 0600，仅接受同一用户。**本机连接是正常传输路径**，无需在浏览器里打开页面。
- 插件按最多 4 秒一块接收 WAV，短录音可以一起取回。每批最多 8 块，逐块保持原始采样和消息顺序。收到完整一批后，才对其中已结束的录音逐条核对回执并清除。长录音可以跨批接收。若整批输出被截断，接收端从该批起点改为单块读取。中断时未确认的录音可用原编号重试，直到过期或助手退出。确认表示音频已交给工具，不保证模型已听懂。旧版 6.0 客户端仍按一次性整段读取。面板录音暂存在插件进程内，进程退出即丢失。
- **发送原声会把音频交给 Codex 使用的模型服务。** 音频、编号、转写和回复可能保留在会话历史中。助手缓存清除不会删除会话历史。只录有权分享的声音。
- 辅助功能是系统级权限。助手只在 Codex 前台定位输入框、核对并追加录音编号。直接写入失败时可能临时粘贴编号。期间若有新复制的内容，助手不会用旧剪贴板覆盖它。
- 请保持同一个对话和窗口在前台，直到录音编号出现。助手会核对窗口、标题、输入框和可用的选中标记。无法取得稳定的对话 ID，遇到目标变化或不明确时停止填入。发送前请核对草稿。

### 快捷键和插件分别做什么

按键、录音、暂存和填入由 macOS 助手完成。插件是本项目默认安装的接收端，按编号把 WAV 交给当前对话，另提供可选的录音面板。已安装助手也带有独立接收器 `Contents/Resources/native.cjs`，在支持本地 Node REPL 和音频输出的对话里可用作备用。备用方式仍需明确提交编号。直接向 [Codex App Server](https://developers.openai.com/codex/app-server/) 的 `turn/start` 提交输入需要指定会话。助手不会通过猜测最近活跃的会话来发送音频。

## 升级和开发

右键桌面图标或点菜单栏中的 **检查更新**。默认每天从 GitHub 检查一次公开版本信息，可在菜单栏关闭。检查时只请求版本信息，不附带录音、编号或草稿。点 **下载并安装** 后才下载。助手会核验更新包的 Ed25519 签名和版本，录音、填入或仍有原声待取时暂停升级。本机编译完成后重新打开，保留原有设置。失败时可查看 `~/Library/Logs/Neko Voice/update.log`。

1.5 之前的用户需先处理暂存录音，退出旧助手，运行一次新版安装脚本。无需卸载。临时签名可能要求重新授权。使用证书签名时必须沿用原身份。更新包签名用于核验源码来源，与苹果公证相互独立。

```sh
bash scripts/test.sh            # 隔离的合成音频、插件和输入框测试
bash install.command --no-launch
open "$HOME/Applications/Neko Voice.app"
bash check.command
```

测试会用四条共 18.15 秒的合成录音对比新旧接收方式，报告工具调用次数和本机通信耗时。测试不包含模型理解音频和生成回复的时间。

测试覆盖音频截断、录音中编辑文字、连续追加十段、选区保护、剪贴板恢复、窗口切换、更新包签名及暂存录音保护。测试不使用你的麦克风，也不会发送聊天消息。

## 卸载

先处理待取的录音并退出助手。`bash uninstall.command` 将助手移到废纸篓，保留录音面板。加 `--with-plugin` 同时移除本地插件和市场注册。不会删除聊天历史或原始源码。必要时可在系统设置里撤回权限。

## 作者与协议

Neko Voice 是独立开源项目，与 OpenAI 无隶属关系。源代码采用 [MIT 协议](LICENSE)。

</details>

<details name="neko-language" lang="en" open>
<summary><strong>English</strong></summary>

<strong id="guide-en">Let Codex hear your tone and the feeling behind it.</strong> &nbsp; <a href="#user-content-guide-zh">简体中文</a>

Hold to talk on your Mac. Release to add one recording to the end of your draft. Click Send when you’re ready.

## Copy this prompt and send it to Codex or ChatGPT

```text
Install Neko Voice on my Mac.
Download Neko-Voice-macOS.zip from
https://github.com/DHCFE/neko-voice/releases/latest
and verify it against SHA256SUMS.
Unzip it and follow AGENTS.md for setup and checks.
Show me the shortcut and both recording buttons.
Prefer Computer Use for Neko Voice microphone and Accessibility setup. Ask for any required confirmation. Never send messages for me.
If you can’t run commands on my Mac, guide me step by step.
```

[**Copy the prompt on the website**](https://dhcfe.github.io/neko-voice/?lang=en) · [Try the recorder](https://dhcfe.github.io/neko-voice/?lang=en#demo) · [Download for Mac](https://github.com/DHCFE/neko-voice/releases/latest/download/Neko-Voice-macOS.zip) · [Deployment notes](AGENTS.md) · [Contribute](CONTRIBUTING.md)

## Same request, two tones

Unmute the player and listen for the pause before “forty-five minutes” on the second take. The first time, Codex changes the timer. The second time, it asks whether to try one session first.

https://github.com/user-attachments/assets/08ad0fd8-abc5-4300-a2bf-5006853ebce6

[**Watch with captions · 46s**](https://dhcfe.github.io/neko-voice/?lang=en#film) · [Download English MP4](https://dhcfe.github.io/neko-voice/media/neko-voice-en.mp4?v=6) · [Download Chinese MP4](https://dhcfe.github.io/neko-voice/media/neko-voice-zh.mp4?v=6)

The film shows an earlier version. In 1.5, every recording goes into a draft. Only you click Send.

<sub>AI soundtrack “Mallet Pop” · Gemini TTS voices · Scripted Codex responses. The web demo plays back locally in your browser.</sub>

## Start talking

Keep the local Codex conversation in front. You can write something first, record a few takes, and keep typing.

| Control | How to use it | When you finish |
| --- | --- | --- |
| **Control + Space** | Hold to talk, release to finish | Appends one reference to your draft. Click Send yourself. |
| <img src="docs/media/green.png" width="40" alt=""> **Green mic** | Tap or hold | Adds the reference to your draft. Record another take or send it yourself. |
| <img src="docs/media/cat.png" width="40" alt=""> **Cat recorder** | Tap or hold | Adds one reference per take. Click Send yourself when you’re done. |

Hold and release, or tap once to start and tap again to stop. In tap mode, about two seconds of quiet after speaking also ends the recording. **Esc** cancels the current take. Drag the button to move it.

<details>
<summary>See the setup window</summary>

<img src="docs/media/guide.png" width="472" alt="Neko Voice setup on Mac with the cat recorder selected. The shortcut and desktop button are at the top, followed by microphone and Accessibility permissions.">

</details>

The desktop button appears only when Codex is in front. Right-click it to open settings or hide it. Reopen Neko Voice to bring it back. Tap mode estimates pauses from sound levels on your Mac. It cancels after about ten seconds if it detects no sustained sound. Hold the button if your surroundings are noisy or you like to pause while you speak.

**The message box shows a reference to the recording.** For playback or a transcript, open Voice Note. Stop adds the take to the draft. For review, choose Preview before stopping, then Add. The transcript arrives after you send. Holding and releasing also appends. Slide up to cancel.

Mac helper 1.5.0 · Codex plugin 6.5.0 · MIT

## Record several takes

- **Send them together.** Hold either desktop icon, say the first part and release. You can immediately start the next take. Tapping works too. Once all the references appear, add any text and send the message yourself. The plugin retrieves distinct takes in message order and skips expired ones.
- **Send them separately.** Click Send after each take. Hold Control + Space for the next one or use either desktop icon. Esc cancels only the active take.
- **Already typed something?** A new reference goes at the end, even if you selected some text or edited the draft between recordings.
- **Up to ten takes can wait at once.** Each expires after ten minutes. At capacity, the helper asks you to deal with the pending takes and keeps the oldest one. Stay in the same chat until submission finishes.

## First use

1. Open the Codex desktop app. If you are installing manually, review the downloaded source, extract it with hidden files intact and double-click **install.command**. You can also run `bash install.command` from the project folder.
2. Choose a cat or mic. With your approval, an AI installer should try Computer Use first to enable the microphone and Accessibility for Neko Voice. If unavailable, use Allow and Open Settings in the setup window. Complete any Touch ID or password prompts yourself. No Screen Recording or Input Monitoring access is needed.
3. Open a new, empty local Codex chat. To review before sending, choose either desktop icon and hold it until you see a waveform. Say “What three numbers did I say? Three, five, seven.” Release, check the reference and click Send. See whether Codex heard the numbers. Use a phrase without private details.

If you used the setup prompt above, go straight to the test in a new chat. No additional API key or third-party transcription service is required.

### Requirements

- macOS 13 or later, signed in to a Codex desktop build with local MCP plugins and audio input. The app identifier is `com.openai.codex`. Some builds display the name ChatGPT. Use a local chat. Browsers, remote sessions, Windows and Linux are unsupported. Tested on Apple silicon only.
- The first build requires Xcode or Apple Command Line Tools. If prompted, run `xcode-select --install`, follow the system prompts and rerun the installer.
- Keep the desktop app in the system or user Applications folder. The installer prefers its bundled Node.js 18+ and Codex CLI, falling back to system copies. It runs without sudo. You build the source locally. The app is not notarized. If macOS blocks it, verify its origin and leave Gatekeeper enabled.
- New installations place the helper in `~/Applications/Neko Voice.app` and the plugin in `~/Library/Application Support/Neko Voice/marketplace`. You can move the downloaded archive. If an older installation registered the source directory, keep that directory in place. To launch the helper at login, add it under Login Items in System Settings.

## Choose a shortcut

The default is **Control + Space**. Neko Voice registers it only while Codex is in front. Other apps keep their shortcuts and the helper leaves macOS input sources unchanged. To keep switching input languages with Control + Space in Codex, open `~/Applications/Neko Voice.app` and choose **Option + Space** from the **⋯** menu at the top right. **Control + Shift + Space** is also available.

If registration fails, the helper tries another two-key combination and shows a notice. If the input source menu opens first, select Option + Space. The change takes effect without restarting Codex.

## Troubleshooting

Double-click **check.command** or run `bash install.command --check`. The check verifies the signature, plugin, process startup, local connection and permissions. It leaves the microphone, recordings and chat untouched. Exit code 0 means the basic checks passed, 2 means a permission or shortcut needs attention, and 1 means a check failed. A passing check cannot tell whether an existing chat has reloaded the plugin.

If the helper cannot find the message box, bring the Codex conversation to the front and run `bash check.command --composer`. The helper asks Codex to load its accessibility tree and waits briefly if only the window frame appears. This does not grant system permissions, type, or send anything.

If an empty message box triggers a draft warning, keep Codex in front and run `bash check.command --empty`. It checks locally for an empty field without printing, writing or sending its contents.

| What happened | What to try |
| --- | --- |
| No menu bar icon | Open `~/Applications/Neko Voice.app` again to show settings. If permissions are missing, the shortcut in Codex can reopen setup too. |
| Neko Voice is missing from Accessibility | Use Show in Finder in the setup window, then add that copy with **+** in System Settings. If the switch is on after an upgrade but checks still fail, verify the path. Under Privacy & Security → Accessibility, remove only the outdated Neko Voice entry and add `~/Applications/Neko Voice.app` again. |
| An old chat says the reference expired | Keep the helper open. The updated skill can try the built-in receiver when older tools are unavailable. If the skill is missing, copy the pending reference into a fresh chat before it expires. Acknowledged takes cannot be replayed. |
| No waveform | Bring Codex to the front, check that the helper is running and look for shortcut conflicts. |
| The helper couldn’t verify the target | Keep the original conversation in front, dismiss popovers and click Retry insertion. Verify the field before clicking Send. |
| A take is missing | Right-click the icon for recovery. Use the clipboard fallback only if the take is missing and Retry did not work. |
| The old plugin is still active | Try a new chat first. Restart Codex only if the new tools are still missing. Quitting the helper separately clears its in-memory recordings. |

## Where your audio goes

- Recording starts when you hold the shortcut or hold or tap the floating button. It ends when you stop, cancel or leave Codex. A take that reaches 120 seconds is cancelled. The helper holds up to ten 24 kHz, mono, 16-bit WAV recordings in memory for ten minutes each. Send promptly so the model has time to retrieve them. The helper has no recordings folder or listening network port.
- The message box shows a short request to listen followed by a random identifier. Treat this reference as a temporary access key and keep it private. The plugin retrieves the audio over a local Unix socket restricted to the same user. The directory mode is 0700 and the socket mode is 0600. No browser window is needed.
- The plugin receives chunks of up to four seconds, up to eight chunks per batch, preserving the original samples and message order. It can fetch multiple short takes together or span batches for longer takes. After receiving a complete batch, it acknowledges each finished recording individually so the helper can clear it. If a batch is truncated, the receiver retries one chunk at a time from the start of that batch. You can retry an unacknowledged take with the original reference until it expires or the helper quits. Acknowledgement confirms delivery to the tool. Only the reply can tell you whether the model understood. Legacy 6.0 clients retrieve a full recording once. The optional panel holds its recordings in the plugin process until it exits.
- **Sending the reference gives the model service used by Codex access to your audio.** Audio, references, transcripts and replies may remain in chat history after the helper clears its cache. Only record voices you have permission to share.
- Accessibility is a system-wide permission. Neko Voice locates the Codex composer and appends a reference. A temporary paste may be used if the editor ignores direct insertion. Clipboard restoration is skipped if you copied something else in the meantime.
- Keep the same window and conversation visible until the take appears. The helper checks the window, title, editor and available selection markers. There is no stable thread ID. If the target changes or is ambiguous, it stops. Always check the draft before sending.

### How the shortcut and plugin work together

The Mac helper handles the keys, recording, temporary storage and message entry. The included plugin uses the submitted reference to deliver the WAV to the current conversation. It also provides an optional recording panel. In chats with a local Node REPL and audio output, the helper includes a fallback receiver at `Contents/Resources/native.cjs`. This path also requires an explicitly submitted reference. Calling `turn/start` on the [Codex App Server](https://developers.openai.com/codex/app-server/) requires a specific conversation. The helper never guesses which recent chat should receive your audio.

## Updates and development

Right-click the desktop button or use **Check for Updates** in the menu bar. The helper checks public GitHub release metadata once a day by default. Turn it off in the menu bar. GitHub receives a network request, never audio, references or draft text. Only **Download and Install** downloads a package. The helper checks the Ed25519 signature, version and pending recordings before installation. It preserves preferences and reopens after the local build. If an update fails, see `~/Library/Logs/Neko Voice/update.log`.

For versions before 1.5, finish pending takes, quit Neko Voice and run the new installer once. No uninstall needed. Local ad hoc signing can require fresh permissions. Certificate builds must keep their original signing identity. The release signature authenticates the source archive and is separate from Apple notarization.

```sh
bash scripts/test.sh            # Isolated audio, plugin and editor tests
bash install.command --no-launch
open "$HOME/Applications/Neko Voice.app"
bash check.command
```

The benchmark compares the two receivers on four synthetic takes totaling 18.15 seconds. It reports tool calls and local communication time, excluding model processing and response generation.

Tests cover truncated audio, draft editing during a take, ten successive inserts, selection safety, clipboard restoration, stale windows, update signatures and pending recordings. They do not use your microphone or send chat messages.

## Uninstall

Finish pending takes and quit the helper. Run `bash uninstall.command` to move the helper to the Trash and keep the recording panel, or `bash uninstall.command --with-plugin` to remove the local plugin and marketplace registration too. Chat history and original source files remain. You can revoke permissions in System Settings.

## Credits and license

Neko Voice is an independent open-source project with no affiliation to OpenAI. The source code is available under the [MIT license](LICENSE).

</details>
