# Neko Voice

**Let Codex hear your tone and the feeling behind it.**　[中文](README.md)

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

[![Same request, two tones. Watch the 30-second English film.](docs/media/neko-voice-en.webp)](https://dhcfe.github.io/neko-voice/?lang=en#film)

[**Watch in English · 30 seconds**](https://dhcfe.github.io/neko-voice/?lang=en#film) · [中文版](https://dhcfe.github.io/neko-voice/?lang=zh#film) · [Download the English MP4](https://dhcfe.github.io/neko-voice/media/neko-voice-en.mp4)

“Let’s set the default timer to forty-five minutes.” Listen for the pause in the second take. The film shows how to send with the keyboard, save a draft with the green mic, and preview audio in the plugin. The voices were synthesized with Gemini TTS in Google AI Studio. Codex responses are scripted for the film.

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
