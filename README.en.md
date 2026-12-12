# Neko Voice

**Let Codex hear your tone and the feeling behind it.**

<details>
<summary><b>简体中文</b> · 安装提示词、短片和使用方法</summary>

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

[完整中文说明、系统要求与隐私](README.md)

</details>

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

## What you need

macOS 13+, a signed-in Codex desktop app supporting local plugins and audio input, Node 18+ and Apple Command Line Tools. The installer prefers the desktop runtimes. Tested on Apple silicon. Source distribution, built and signed locally, not notarized.

1. Review the downloaded source and keep hidden files. Double-click **install.command** or run `bash install.command` from this folder. Only approve software you trust. Do not turn off Gatekeeper.
2. Allow the helper to use your microphone and Accessibility. Accessibility is used to locate the Codex editor, insert a reference and verify the Send or Queue control before sending one Return event to the focused composer. Run `bash check.command` to check the installation.
3. Open a new local Codex chat. Choose the green mic and hold it to record a short non-sensitive phrase and release. Check the reference, then click Send. A second take can be appended before sending. Check whether the model understood the phrase.
4. Hold Control + Space in an empty composer to submit on release. Esc cancels. Switch to Option + Space in the helper if the system shortcut conflicts. Do not switch chats while recording or submitting. Existing drafts, unavailable controls and ambiguous editors can stop automatic sending.

If an upgrade leaves Accessibility enabled in System Settings but `check.command` still reports it missing, confirm the app path. In Privacy & Security → Accessibility, remove the old Neko Voice entry and add `~/Applications/Neko Voice.app` again. Repeat the check. Locally signed builds may need fresh permissions after an update.

## Privacy

The helper keeps up to ten takes in memory for up to ten minutes each. A take can be up to two minutes. Anyone with access to the same local account and the reference may be able to retrieve a pending recording. Treat references as private. The helper can briefly use and restore the clipboard. Sending the reference lets the plugin supply audio to the model. Audio may be retained in chat history. The web demo is separate and plays only in the browser.

Finish pending takes and quit the helper before uninstalling. Run `bash uninstall.command --with-plugin` to remove both parts. The helper alone can be removed without that flag. Chat history is unaffected.

[Deployment notes](AGENTS.md) · [Contributing](CONTRIBUTING.md) · [MIT](LICENSE). Independent project, not affiliated with OpenAI.
