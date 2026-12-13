<p align="center">
  <img src="public/KokoroMaclogo.png" alt="KokoroMac Logo" width="64" />
  <br />
  <h1 align="center">KokoroMac</h1>
  <p align="center">适用于 Mac 的本地化、开放权重文本转语音工作室。</p>
  <p align="center">
    <a href="https://github.com/DynastyKids/KokoroMac_continue/releases/latest"><img src="https://img.shields.io/github/v/release/DynastyKids/KokoroMac_continue?style=flat-square&color=blue" alt="最新版本" /></a>
    <a href="./LICENSE.txt"><img src="https://img.shields.io/github/license/DynastyKids/KokoroMac_continue?style=flat-square&color=green" alt="许可证" /></a>
    <img src="https://img.shields.io/badge/macOS-14.6%2B-blue?style=flat-square" alt="macOS" />
    <img src="https://img.shields.io/badge/100%25-离线-brightgreen?style=flat-square" alt="离线" />
  </p>
</p>

<p align="center">
  <a href="./README.md">English</a> | <a href="./README-ZH.md">中文文档</a>
</p>

## 简介

KokoroMac 是一款原生 macOS 桌面应用程序，将 [Kokoro TTS](https://github.com/hexgrad/kokoro) 的强大功能直接带到您的 Apple Silicon Mac 上。它提供了一个美观且易于使用的界面，让您能够完全离线地从文本生成高质量语音。

由最先进的、拥有 8200 万参数的开放权重 Kokoro 模型驱动，KokoroMac 在初始设置后无需互联网连接，无需 API 密钥，且没有任何数据会离开您的设备。只需输入、生成并导出即可。

## ✨ 核心特性

*   🚀 **100% 离线与隐私保护：** 完全在设备端运行。您的文本和生成的音频永远不会离开您的 Mac。
*   🧠 **英文与普通话模型：** 英语音色使用 [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M)，普通话音色使用 [Kokoro-82M-v1.1-zh](https://huggingface.co/hexgrad/Kokoro-82M-v1.1-zh)。
*   🎧 **双音色对比：** 为同一段文本分别选择两个音色和生成语速，比较波形并单独下载；将 Player 2 设为 **None** 即可只生成一份。
*   📚 **示例文本：** 内置 The Big Bang Theory、Paraphrasing 和 William Shakespeare，并配好两个音色。
*   ⏸️ **数学级精准停顿：** 使用可编辑的文本标记（如 `[breaktime=1.0s]`）插入精确停顿，预设为 0.5、1、2、5 秒。后端会裁剪 AI 衰减音频并拼接精确的数字静音，实现完美的有声书节奏控制。
*   🗣️ **自定义音素发音 (Phoneme Overrides)：** 使用国际音标 (IPA) 强制指定生僻词或专有名词的准确发音，且不会破坏文本格式。
*   🎨 **美观的原生 UI：** 具备“纯黑 (True Dark)”模式、环境主题，以及带有拖拽进度和悬停时间戳功能的交互式波形播放器。
*   ⚡ **智能资源管理：** 在闲置一段时间后自动从 RAM 中卸载 AI 模型，确保您的 Mac 保持流畅运行。
*   📦 **Python 环境管理：** 检测本地 Python 安装，创建独立环境，并在切换版本时复用已完成设置的 KokoroMac 环境。

## ⚙️ 系统要求

KokoroMac 被设计为自给自足的应用，会在初始设置期间自动安装 Python、`espeak-ng` 以及所有 AI 模型。使用前需要满足以下条件：

*   **macOS 14.6 (Sonoma)** 或更高版本。
*   **Apple Silicon (M1/M2/M3/M4)** Mac。
*   **[Homebrew](https://brew.sh/)：** 设置时可选择 Python 3.10–3.12（默认 3.12）；应用会检测常见位置中已安装的 Apple Silicon Python（包括 Homebrew、python.org、pyenv 和 Conda），并使用它创建独立环境；未安装时通过 Homebrew 安装所选版本及 `espeak-ng`。目前的 Kokoro 软件包不支持在新环境中使用 Python 3.7–3.9 或 3.13 及更高版本。（如果缺失，设置向导将提供用于安装它的确切终端命令）。
*   **互联网连接：** 设置或更新依赖及下载模型时需要；完成设置后可离线生成。

## 📥 安装与设置

**当前 fork 版本：0.5.0。** [上游 Releases](https://github.com/arinltte/KokoroMac/releases/latest) 属于原项目，可能不包含此 fork 的功能。

### 安装发布版本

1. 发布后，从[本 fork 的 Releases 页面](https://github.com/DynastyKids/KokoroMac_continue/releases/latest)下载 `KokoroMac` 安装包。原项目的 DMG 也可从[上游 Releases 页面](https://github.com/arinltte/KokoroMac/releases/latest)下载。
2. 打开 DMG 或解压 ZIP，将 `KokoroMac.app` 拖入“应用程序”文件夹。
3. 如果 macOS 拦截未经公证的应用，打开终端并运行：
   ```bash
   xattr -rd com.apple.quarantine /Applications/KokoroMac.app
   ```
4. 启动应用并按照设置向导操作。

### 从源码构建

在 Apple Silicon Mac 上用 Xcode 打开 `KokoroMac.xcodeproj`，构建并运行 `KokoroMac` scheme。设置向导会安装 Python 依赖并下载英文和中文模型，请预留下载时间与磁盘空间。已有安装更新后可能需要再次完成设置以启用中文。

以后如需切换 Python，在 **About → Change Python Version** 中选择版本。列表会显示检测到的 Python，已经完成设置的 KokoroMac 环境标记为 **Ready**；选择它会直接切换，无需重新安装依赖或下载模型。点击 **Back to App** 可返回且不切换。如果只检测到 Python 解释器，还没有完成对应的 KokoroMac 环境，应用会用该解释器创建独立虚拟环境并执行设置。

## 🚀 快速开始

1. 在 **Speech Text** 中输入或粘贴文本；也可以点击工具箱下方的 **Sample Text**，载入示例和两个预设音色。载入示例会替换当前文本。
2. 如需停顿，在 **Speech Toolbox** 中插入预设，再直接编辑文本，例如 `[breaktime=1.25s]`。预设时长为 0.5、1、2、5 秒。也可以通过工具箱或 `[Kokoro](/kˈOkəɹO/)` 这样的语法指定音素。
3. 分别为两个播放器选择音色和 **Speech Speed**（0.5x–1.5x）。语速在生成时生效，生成后调整会用于下一次生成。将 Player 2 设为 **None** 可只生成 Player 1。
4. 点击 **Generate Speech**。Player 1 先生成并自动播放；如果 Player 2 选择了音色，随后会生成第二份。可以点击波形调整进度，使用播放按钮暂停或继续。
5. 点击各播放器的 **Download**，将 WAV 保存到 macOS“下载”文件夹。文件名格式为 `yyyy-MM-dd-HH-mm-ss-<音色 ID>-<速度>-p1.wav`（第二个播放器为 `-p2.wav`），例如 `2026-12-13-15-30-00-af_heart-0.8x-p1.wav`。文件名记录该音频生成时的设置；同名文件不会被覆盖。

### 示例文本

| 示例 | Player 1 | Player 2 |
| :--- | :--- | :--- |
| The Big Bang Theory | `af_heart` | `am_michael` |
| Paraphrasing | `bf_emma` | `bm_george` |
| William Shakespeare | `af_sarah` | `bm_fable` |

选择示例时会保留当前两个播放器的语速；如有需要，请在生成前调整。

## 命令行使用

完成应用内的首次设置后，可直接运行应用包中的可执行文件：

```bash
/Applications/KokoroMac.app/Contents/MacOS/KokoroMac --help
/Applications/KokoroMac.app/Contents/MacOS/KokoroMac --list-speakers
/Applications/KokoroMac.app/Contents/MacOS/KokoroMac -s af_heart -l en -o speech.wav "Hello, world."
/Applications/KokoroMac.app/Contents/MacOS/KokoroMac --speaker bf_emma --lang en-gb --content "Hello!" --output british.wav
/Applications/KokoroMac.app/Contents/MacOS/KokoroMac -l zh -s zf_001 -o chinese.wav "你好，世界。"
```

使用最后一个位置参数或 `--content` 提供要朗读的文本。默认输出为 `output.wav`；如需覆盖现有文件，使用 `--force`。程序以离线模式读取本地缓存的模型和声音。默认语言为美式英语；未指定 `--lang` 时，选择英式或普通话声音会自动使用对应语言。`--help` 列出所有选项和支持的语言代码。普通话使用独立的 Kokoro v1.1-zh 模型及 `misaki[zh]`，会在设置或升级时下载；日语仍需另行安装 `misaki[ja]`。已有用户更新后需运行一次设置向导。

## 🔒 数据与隐私

KokoroMac 尊重您的隐私。所有处理均在本地进行。没有遥测数据，没有云端 API。

| 位置 | 内容 |
| :--- | :--- |
| `~/.KokoroMac/Python3XX` | 所选 Python 版本的隔离虚拟环境和 pip 包（例如 `Python311`）。 |
| `~/.KokoroMac/Cache` | Hugging Face 缓存，包含英文和普通话模型权重及声音库。 |
| `~/.KokoroMac/Temp` | 生成的临时 `.wav` 文件（在应用启动时自动清理）。 |
| `~/.KokoroMac/server.py` | 本地 FastAPI 后端脚本，用于桥接 Swift UI 与 Python TTS 引擎。 |

## 卸载方法

要完全移除 KokoroMac 及所有下载的 AI 模型/依赖项，请运行：
```bash
rm -rf /Applications/KokoroMac.app
rm -rf ~/.KokoroMac
```

## 🤝 贡献指南

欢迎贡献。无论是错误报告、功能建议、文档改进还是 Pull Request，我们都不胜感激。

贡献方式：
1.  Fork 该仓库。
2.  创建功能分支：`git checkout -b feature/your-feature-name`
3.  提交您的更改并附上清晰的提交信息。
4.  针对 `main` 分支发起 Pull Request，并说明您更改的内容及原因。

要报告错误或请求新功能，请提交 [issue](https://github.com/DynastyKids/KokoroMac_continue/issues)。对于错误报告，请包含您的 macOS 版本和重现步骤。

## 📜 许可证

KokoroMac 基于 MIT 许可证分发。详情请参阅 [LICENSE.txt](LICENSE.txt)。

<p align="center">
  <i>Logo by GUMO · https://www.instagram.com/gumoooo._/</i>
</p>

<p align="center">
  <i>Developed by <a href="https://github.com/arinltte">arinltte</a> · Forked and enhanced by <a href="https://github.com/DynastyKids">Wentworth G</a></i>
</p>
