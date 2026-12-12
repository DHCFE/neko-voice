# 一起修录音机

如果你刚好遇到了一个难复现的 bug，可以先写出出现故障之前的三个动作。欢迎复现步骤、翻译、录音机声音设计和代码改动。

- 在 Mac 上运行 `bash scripts/test.sh`。测试用合成波形和独立剪贴板。改动录音交付时请同时测取消、切换聊天、已有草稿、重复触发与旧版兼容。
- 网页在 `docs/`。用 `python3 -m http.server 8200 --bind 127.0.0.1 --directory docs` 后打开 http://127.0.0.1:8200/ 。试试播放、变声、换一只、录音和清除。网页录音应留在当前页，不加载跟踪器或远程脚本。
- 若开发环境已有 Playwright 和 Chrome，在上述网页服务启动后可选运行 `node Tests/film.cjs`，也可在命令后加上 Pages 地址。测试覆盖双语配音、视频播放、字幕、语言切换和下载链接。安装原声无需这两个工具。
- 提交前查看 `git diff --cached`。不要附上真实录音、录音编号、聊天记录、完整本机日志、签名、密钥或编译好的应用。安全问题请先私下联系维护者。
- 请在 PR 里写明修改动机、验证方式及仍未验证的行为。贡献沿用项目的 MIT 协议。

## 发布原声

1. 每次发布都提升 Info.plist 的版本和构建号，即使只改了插件。注册表中的插件有独立版本号。版本标签使用 v 加三段数字。
2. 先运行 bash scripts/test.sh，再验证已安装的面板、在隔离账号目录中安装两次，最后用获准的空白草稿验证连续追加。不要让测试自动发消息。
3. 在发布机器上运行 bash scripts/package.sh 指定一个空目录。它只打包 Git 跟踪的源码，签名绑定标签和安装包摘要。签名私钥只保存在发布者的 ~/Library/Application Support/Neko Voice Publisher 下，禁止上传、打印或放入安装包。请离线安全备份。安装用户不需要此密钥。
4. 在 GitHub 正式版附加 Neko-Voice-macOS.zip、同名 .sig 和 SHA256SUMS，先验证全部资产再将草稿设为正式版。不能替换同版本的安装包，需要发新版本。发布后再次下载并验证。旧版助手没有检查入口，需要手动安装一次。
5. 独立分叉应修改 Sources/Updates.swift 中的仓库和信任公钥。仅在建立自己的发布渠道时，用 swift scripts/sign-release.swift init 生成新的密钥。不要为上游项目重新生成密钥。遗失密钥时，旧安装无法认证新签名，需要通过可核实的独立渠道手动升级。

## Release checklist

Bump the helper version for every release, including plugin-only changes. Run the tests, then run bash scripts/package.sh with an empty output directory on the publisher Mac. Attach the ZIP, detached signature and SHA256SUMS to a draft release tagged with the exact version. Verify all three files before publishing. Only the release maintainer needs the Ed25519 private key. Keep an encrypted offline backup outside the repository. Forks need their own public key and GitHub URLs. This signature authenticates updates independently of how macOS signs a local build.
