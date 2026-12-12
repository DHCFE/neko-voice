# Neko Voice · 原声

**让 Codex 听见你的语气，也听见话里的情感。**

<details>
<summary><b>English</b> · Setup prompt, short film and controls</summary>

Hold to talk on your Mac, then release to send your voice to the current Codex chat. Even the pause before “forty-five minutes” comes through.

## Copy this prompt and send it to Codex or ChatGPT

```text
Install Neko Voice on my Mac.
Download Neko-Voice-macOS.zip from
https://github.com/DHCFE/neko-voice/releases/latest
and verify it against SHA256SUMS.
Unzip it and follow AGENTS.md for setup and checks.
Show me the shortcut and both recording buttons.
I’ll grant permissions. Don’t send messages.
If you can’t run commands on my Mac, guide me step by step.
```

[**Copy the prompt on the website**](https://dhcfe.github.io/neko-voice/?lang=en) · [Try the recorder](https://dhcfe.github.io/neko-voice/?lang=en#demo) · [Download for Mac](https://github.com/DHCFE/neko-voice/releases/latest/download/Neko-Voice-macOS.zip) · [Deployment notes](AGENTS.md)

## Same request, two tones

Listen for the pause before “forty-five minutes” on the second take. The first time, Codex changes the timer. The second time, it asks whether to try one session first.

https://github.com/user-attachments/assets/08ad0fd8-abc5-4300-a2bf-5006853ebce6

[**Watch with captions · 46s**](https://dhcfe.github.io/neko-voice/?lang=en#film) · [Download English MP4](https://dhcfe.github.io/neko-voice/media/neko-voice-en.mp4?v=6) · [Download Chinese MP4](https://dhcfe.github.io/neko-voice/media/neko-voice-zh.mp4?v=6)

<sub>AI soundtrack “Mallet Pop” · Gemini TTS voices · Scripted Codex responses. The web demo plays back locally in your browser.</sub>

## Start talking

Keep a local Codex chat in front with an empty composer. Pick a desktop button during setup, or right-click it later to switch. Both keep the keyboard shortcut.

| Control | How to use it | When you finish |
| --- | --- | --- |
| **Control + Space** | Hold to talk, release to finish | Submits once to the verified chat. A busy chat may queue your message. |
| <img src="docs/media/green.png" width="40" alt=""> **Green mic** | Tap or hold | Adds the reference to your draft. Record another take or send it yourself. |
| <img src="docs/media/cat.png" width="40" alt=""> **Little cat** | Tap or hold | Submits when recording ends. A previous voice draft stays manual. |

Hold and release, or tap once to start and tap again to stop. In tap mode, about two seconds of quiet after speaking also ends the recording. **Esc** cancels the current take. Drag the button to move it.

The Mac helper keeps the audio in memory. A local plugin lets the model retrieve the original WAV using the reference in your message.

[Full English guide, requirements and privacy](README.en.md)

</details>

在 Mac 上按住说话，松开就把原声发到当前 Codex 对话。说到「四十五分钟」前的那一下停顿，也一起发过去了。

## 复制这段提示词，发给 Codex 或 ChatGPT

```text
请帮我在 Mac 上安装并配置 Neko Voice。
从 https://github.com/DHCFE/neko-voice/releases/latest
下载 Neko-Voice-macOS.zip，用同版 SHA256SUMS 校验，
解压后按 AGENTS.md 安装并自检。
安装后请告诉我快捷键和两种录音键的用法。
权限由我确认，请勿代发消息。若无法操作我的 Mac，请分步指导我。
```

[**打开官网，一键复制**](https://dhcfe.github.io/neko-voice/?lang=zh)　·　[试玩录音机](https://dhcfe.github.io/neko-voice/?lang=zh#demo)　·　[手动下载](https://github.com/DHCFE/neko-voice/releases/latest/download/Neko-Voice-macOS.zip)　·　[部署说明](AGENTS.md)　·　[参与贡献](CONTRIBUTING.md)

## 同一句话，两种语气

打开声音，听第二遍「四十五分钟」前的停顿。第一次，演示里的 Codex 直接改了计时器。第二次，它先问「要不先试一轮？」

https://github.com/user-attachments/assets/67bdf0ac-0fab-419e-b39d-6cfab01fda39

[**双语字幕版 · 46 秒**](https://dhcfe.github.io/neko-voice/?lang=zh#film) · [下载中文 MP4](https://dhcfe.github.io/neko-voice/media/neko-voice-zh.mp4?v=6) · [下载英文 MP4](https://dhcfe.github.io/neko-voice/media/neko-voice-en.mp4?v=6)

<sub>AI 配乐《马林巴流行》 · Gemini TTS 合成配音 · Codex 回复为情境演示。网页试玩的声音只在当前浏览器里回放。</sub>

## 说一句，还是多录几段？

打开 Codex 对话，留空输入框。首次设置可以选一种桌面录音键，右键图标随时切换。两种图标都保留快捷键，遇到冲突时请看设置里显示的组合。

| 入口 | 操作 | 说完以后 |
| --- | --- | --- |
| **Control + 空格** | 按住说话，松开结束 | 核对输入框后自动发送，Codex 正在回复时可排队 |
| <img src="docs/media/green.png" width="40" alt=""> **绿色麦克风** | 轻点或按住 | **只填入**。可连录多段，自己点发送 |
| <img src="docs/media/cat.png" width="40" alt=""> **小猫录音机** | 轻点或按住 | **自动发送**。有原声草稿时只追加，保留你确认发送的机会 |

轻点开始录音后，再点一次或停顿约两秒结束。按住录音时松开结束。按 **Esc** 取消当前这段。拖动图标可移动位置。

<details>
<summary>看看第一次打开时的设置窗口</summary>

<img src="docs/media/guide.png" width="472" alt="快捷键与两种图标的设置示例，图中选择了小猫录音机">

</details>

桌面录音键只在 Codex 位于前台时显示。右键可打开设置或隐藏，重新打开 Neko Voice 可恢复显示。轻点模式通过本机音量估算停顿，不进行语音识别，嘈杂环境或长停顿时建议按住说话。轻点后约 10 秒没有检测到持续的声音会取消。输入框里显示的是原声引用，**不会自动填入转写文本**。想试听或要逐字稿时，可以说「打开原声听写」使用面板。

macOS 助手 1.4.0 · Codex 插件 6.3.0 · MIT

## 连续录几段

- **想一起发**，按住绿色麦克风说第一段，松开后可以立刻再按住说第二段。也可以每段都用轻点模式。等输入框里的编号齐了，再加文字或点发送。插件按消息中不同编号出现的顺序取回各段，遇到失效的编号仍会继续处理后面几段。
- **想逐条发**，按住 Control + 空格，说完松开，接着按下一次即可。新录音可以在上一段提交完成前开始，写入会依次进行。助手会先确认「发送」或「排队」可用。无法确认时请检查草稿，不会反复尝试提交。快捷键接在已有原声草稿后也要手动发送。Esc 仅取消正在录的这一段。
- **已有手写文字**，助手保留原稿。点击「复制编号」后自行粘贴，或右键录音键选「找回录音」，按时间逐条找回仍有效的编号。若出现「请核对是否已发送」，先看对话和输入框，避免重复发送。
- **最多同时暂存 10 段**，每段各有 10 分钟有效期。录完尽快发送。满额时会提示先处理已有录音，不会挤掉第一段。不要在录制或发送中切换对话。

## 第一次使用

1. 在 Mac 打开支持本地插件的 Codex 桌面应用，解压项目，双击 **install.command**。保留解压出来的完整目录结构。终端里也可以在项目根目录执行 `bash install.command`。
2. 先选绿色麦克风或小猫录音机。在「原声」窗口点 **允许**，授权麦克风。点 **去设置**，在辅助功能里启用 **Neko Voice**。窗口会自动更新状态。系统要求 Touch ID 或密码时由本人确认。无需开启屏幕录制或输入监控。
3. 点 **前往 Codex**，开一个空白新对话。要先检查草稿，可选绿色麦克风，按住它，看到波形后说一句「请告诉我刚才说的数字，三五七」，松开鼠标，检查输入框里的编号后手动发送。看回复是否听对。请在这个测试里避免使用私人信息。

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

输入框看似空白却提示「已有草稿」时，保持 Codex 对话在前台，用 `bash check.command --empty` 核对空框识别。此检查会在本机判断输入框是否为空，不输出输入内容，不写入或发送。只检查输入框位置可用 `bash check.command --composer`。

| 遇到的情况 | 如何处理 |
| --- | --- |
| 菜单栏没有图标 | 双击 `~/Applications/Neko Voice.app`。已运行时重新打开可显示设置。权限不齐时，在 Codex 按快捷键也可继续设置。 |
| 辅助功能列表没有原声 | 在原声窗口点「在访达中显示此版本」，用系统设置里的加号添加当前程序。如果升级后开关已开、自检仍显示「待允许」，核实路径后在「隐私与安全性 → 辅助功能」中选中旧 Neko Voice，点「−」，再用「＋」添加 `~/Applications/Neko Voice.app`。仅移除本应用的旧条目。 |
| 权限已允许但旧对话报过期 | 先保持助手运行。新版技能支持在旧工具不可用时通过内置接收器补读。若旧对话未加载技能，打开新对话，尽快把还未取走的原编号复制过去。确认读取过的编号不能重放。 |
| 没出现波形 | 确保 Codex 在最前面、助手已启动，检查是否有快捷键冲突。 |
| 看到「仅暂存」或「未发送」 | 助手没有找到唯一的对话输入框。说完松开空格，点底部浮条的「复制编号」，收起菜单或弹窗，核对目标对话后粘贴发送。浮条显示 12 秒，之后可在原声设置里复制尚未取走的编号。 |
| 无法填入或自动发送 | 先检查输入框。已有编号时核对目标对话，必要时手动发送一次。空白时从设置或菜单选择「复制待取的录音编号」，手动粘贴。请勿重复发送。 |
| 仍在用旧版插件 | 先开新对话，仍缺少新版工具时再重启 Codex。重启 Codex 和退出原声助手是不同操作。退出助手会清空它的内存。 |

## 录音去了哪里

- 快捷键仅在 Codex 前台注册。按住快捷键、按住或轻点悬浮按钮时启动麦克风，结束录音、取消或离开 Codex 时停止。单次最长 120 秒，达到上限自动取消。录音为 24 kHz 单声道 16 位 WAV。助手只暂存在内存，最多 10 条，10 分钟后失效。请在录完后的 10 分钟内发送，给模型留出取件时间。助手没有音频文件夹或网络监听端口。
- 聊天输入框显示「请听原声」和随机编号。编号是临时取件凭据，请勿分享。插件用当前用户的 Unix socket 取回录音。目录权限 0700，socket 权限 0600，仅接受同一用户。**本机连接是正常传输路径**，无需在浏览器里打开页面。
- 插件按最多 4 秒一块接收 WAV，短录音可以一起取回。每批最多 8 块，逐块保持原始采样和消息顺序。收到完整一批后，才对其中已结束的录音逐条核对回执并清除。长录音可以跨批接收。若整批输出被截断，接收端从该批起点改为单块读取。中断时未确认的录音可用原编号重试，直到过期或助手退出。确认表示音频已交给工具，不保证模型已听懂。旧版 6.0 客户端仍按一次性整段读取。面板录音暂存在插件进程内，进程退出即丢失。
- **发送原声会把音频交给 Codex 使用的模型服务。** 音频、编号、转写和回复可能保留在会话历史中。助手缓存清除不会删除会话历史。只录有权分享的声音。
- 辅助功能是系统级权限。助手用它定位前台 Codex 输入框、核对草稿和提交控件。自动发送时只向验证过的前台 Codex 输入框投递一次回车键。直接写入无效且输入框仍为空或仍与助手上次填入的原声草稿完全相同时，助手临时粘贴编号并尝试恢复原剪贴板，不覆盖中途新复制的内容。剪贴板管理器可能记录编号。手动选择「复制待取的录音编号」会替换剪贴板。
- 输入框查找会检查多个辅助功能标签。无标签时还会核对编辑器附近的听写、模型等控件。底部位置仅用来查找候选控件，程序不会按坐标点击。原生助手无法取得稳定的对话 ID，会核对窗口、标题、输入框和可用的选中标记。已有草稿、目标不确定或内容不匹配时停止自动发送。只有同一个输入框内未经编辑、仍有效的原声草稿才允许在末尾追加。仍有界面复用或识别不全的风险。使用快捷键单独发送时请先留空输入框，录音到提交期间不要切换聊天、添加附件或改变焦点。只有收到针对原声内容的回答才能确认整条链路。

### 快捷键和插件分别做什么

按键、录音、暂存和填入由 macOS 助手完成。插件是本项目默认安装的接收端，按编号把 WAV 交给当前对话，另提供可选的录音面板。已安装助手也带有独立接收器 `Contents/Resources/native.cjs`，在支持本地 Node REPL 和音频输出的对话里可用作备用。备用方式仍需明确提交编号。直接向 [Codex App Server](https://developers.openai.com/codex/app-server/) 的 `turn/start` 提交输入需要指定会话。助手不会通过猜测最近活跃的会话来发送音频。

## 升级和开发

相同源码且签名验证通过时会复用现有助手。升级助手前先处理待取的录音，在原声窗口右上角的菜单或菜单栏中退出，再执行安装。首次安装不需要开发者证书。默认使用本机临时签名，改动原生程序后可能需重新授权。使用证书签名的版本需要本人同意后在本机通过 `NEKO_SIGN_IDENTITY` 指定相同身份。安装器拒绝将证书签名静默替换为临时签名。不要把证书、密钥、个人路径或录音放入分发包。

```sh
bash scripts/test.sh            # 隔离的合成音频、插件和输入框测试
bash install.command --no-launch
open "$HOME/Applications/Neko Voice.app"
bash check.command
```

测试会用四条共 18.15 秒的合成录音对比新旧接收方式，报告工具调用次数和本机通信耗时。测试不包含模型理解音频和生成回复的时间。

测试覆盖批量传输截断后的重试、空段落中的占位换行、用户输入的实际换行、录音与提交交叠、连录 10 段、混用快捷键和悬浮按钮、切换目标、保留文字、同条消息内多编号的接收顺序、独立接收器，以及 16 秒、约 29 秒、120 秒和跨段一个采样的 WAV，逐样本比对、插件重启、中断重试、错误回执、重复取件、旧版兼容、面板逐字稿以及输入框、剪贴板、手势和停顿判断模拟。不会读取真实对话或麦克风。插件升级后请用新对话验证。部署细节见 [AGENTS.md](AGENTS.md)。

## 卸载

先处理待取的录音并退出助手。`bash uninstall.command` 将助手移到废纸篓，保留录音面板。加 `--with-plugin` 同时移除本地插件和市场注册。不会删除聊天历史或原始源码。必要时可在系统设置里撤回权限。

## 作者与协议

Neko Voice 是独立开源项目，与 OpenAI 无隶属关系。源代码采用 [MIT 协议](LICENSE)。
