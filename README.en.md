# Neko Voice

**Let Codex hear your tone and the feeling behind it.**　[中文](README.md)

“Sure!” sounds different from “Um… sure.” Hold to talk on your Mac, then release to send your voice to the current Codex chat.

## Copy this prompt and send it to Codex or ChatGPT

```text
Install Neko Voice on my Mac.
Download Neko-Voice-macOS.zip from
https://github.com/DHCFE/neko-voice/releases/latest
and verify it against SHA256SUMS.
Unzip it and follow AGENTS.md for setup and checks.
I’ll grant permissions. Don’t send messages.
If you can’t run commands on my Mac, guide me step by step.
```

[**Copy the prompt on the website**](https://dhcfe.github.io/neko-voice/?lang=en) · [Try the recorder](https://dhcfe.github.io/neko-voice/?lang=en#demo) · [Download for Mac](https://github.com/DHCFE/neko-voice/releases/latest/download/Neko-Voice-macOS.zip) · [Deployment notes](AGENTS.md)

[![Neko Voice cassette recorder. Open the interactive demo.](docs/cover-en.png)](https://dhcfe.github.io/neko-voice/?lang=en)

A native menu bar helper captures audio on your Mac. A local plugin lets the model retrieve the original WAV from a temporary reference. Use the floating microphone to add several takes to a draft before sending it.

## What you need

macOS 13+, a signed-in Codex desktop app supporting local plugins and audio input, Node 18+ and Apple Command Line Tools. The installer prefers the desktop runtimes. Tested on Apple silicon. Source distribution, built and signed locally, not notarized.

1. Review the downloaded source and keep hidden files. Double-click **install.command** or run `bash install.command` from this folder. Only approve software you trust. Do not turn off Gatekeeper.
2. Allow the helper to use your microphone and Accessibility. Accessibility is used to locate the Codex editor, fill references and click Send. Run `bash check.command` to check the installation.
3. Open a new local Codex chat. Hold the floating mic to record a short non-sensitive phrase and release. Check the reference, then click Send. A second take can be appended before sending. Check whether the model understood the phrase.
4. Hold Control + Space in an empty composer to submit on release. Esc cancels. Switch to Option + Space in the helper if the system shortcut conflicts. Do not switch chats while recording or submitting. Existing drafts, busy chats and ambiguous editors can stop automatic sending.

## Privacy

The helper keeps up to ten takes in memory for up to ten minutes each. A take can be up to two minutes. Anyone with access to the same local account and the reference may be able to retrieve a pending recording. Treat references as private. The helper can briefly use and restore the clipboard. Sending the reference lets the plugin supply audio to the model. Audio may be retained in chat history. The web demo is separate and plays only in the browser.

Finish pending takes and quit the helper before uninstalling. Run `bash uninstall.command --with-plugin` to remove both parts. The helper alone can be removed without that flag. Chat history is unaffected.

[Deployment notes](AGENTS.md) · [Contributing](CONTRIBUTING.md) · [MIT](LICENSE). Independent project, not affiliated with OpenAI.
