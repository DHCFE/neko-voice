# Neko Voice

[Play with the cassette recorder](https://dhcfe.github.io/neko-voice/) · [Download the source installer](https://github.com/DHCFE/neko-voice/releases/download/v1.3.1/Neko-Voice-macOS.zip) · [中文](README.md)

Send the sound of a laugh, a pause or a question to a local Codex desktop chat. A native menu bar helper captures audio on your Mac. A local plugin lets the model retrieve the original WAV from a temporary reference. The helper also offers a floating microphone for building a draft with several takes.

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
