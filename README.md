<p align="center">
  <img src="public/KokoroMaclogo.png" alt="KokoroMac Logo" width="64" />
  <br />
  <h1 align="center">KokoroMac</h1>
  <p align="center">Local, Open-Weight Text-to-Speech Studio for Mac.</p>
  <p align="center">
    <a href="https://github.com/DynastyKids/KokoroMac_continue/releases/latest"><img src="https://img.shields.io/github/v/release/DynastyKids/KokoroMac_continue?style=flat-square&color=blue" alt="Latest Release" /></a>
    <a href="./LICENSE.txt"><img src="https://img.shields.io/github/license/DynastyKids/KokoroMac_continue?style=flat-square&color=green" alt="License" /></a>
    <img src="https://img.shields.io/badge/macOS-14.6%2B-blue?style=flat-square" alt="macOS" />
    <img src="https://img.shields.io/badge/100%25-Offline-brightgreen?style=flat-square" alt="Offline" />
  </p>
</p>

<p align="center">
  <a href="./README.md">English</a> | <a href="./README-ZH.md">中文文档</a>
</p>

## Introduction

KokoroMac is a native macOS desktop application that brings the power of [Kokoro TTS](https://github.com/hexgrad/kokoro) directly to your Apple Silicon Mac. It provides a beautiful, easy-to-use interface for generating high-quality speech from text completely offline.

Powered by the state-of-the-art, open-weight 82M parameter Kokoro model, KokoroMac requires no internet connection, no API keys, and no data leaves your machine after the initial setup. Just type, generate, and export.

<video src="https://github.com/user-attachments/assets/edb29c04-dcc5-4044-a78b-90a58a0b9e3a" controls width="800"></video>

## ✨ Top Features

*   🚀 **100% Offline & Private:** Runs entirely on-device. Your text and generated audio never leave your Mac.
*   🧠 **English and Mandarin models:** Uses [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) for the English voices and [Kokoro-82M-v1.1-zh](https://huggingface.co/hexgrad/Kokoro-82M-v1.1-zh) for Mandarin voices.
*   🎧 **Two independent voices:** Generate the same text with two voice and speed selections, compare their waveforms, and download either result. Select **None** for Player 2 to generate just one result.
*   📚 **Sample texts:** Load The Big Bang Theory, Paraphrasing, or William Shakespeare with two preset voices.
*   ⏸️ **Mathematically Exact Pauses:** Editable pause markers such as `[breaktime=1.0s]`, with 0.5, 1, 2, and 5 second presets. The backend trims AI decay and splices exact digital silence for perfect audiobook pacing.
*   🗣️ **Phoneme Overrides:** Force exact pronunciations for tricky words or proper nouns using the International Phonetic Alphabet (IPA) without breaking text formatting.
*   🎨 **Beautiful Native UI:** Features a "True Dark" mode, ambient themes, and an interactive waveform player with seek and hover timestamps.
*   ⚡ **Smart Resource Management:** Automatically unloads AI models from RAM after idle periods to keep your Mac running smoothly.
*   📦 **Python environment management:** Detects local Python installations, creates isolated environments, and reuses completed KokoroMac environments when switching versions.

## ⚙️ Requirements

KokoroMac is designed to be self-sufficient and will automatically install Python, `espeak-ng`, and all AI models during the initial setup. However, the following are required beforehand:

*   **macOS 14.6 (Sonoma)** or later.
*   **Apple Silicon (M1/M2/M3/M4)** Mac.
*   **[Homebrew](https://brew.sh/):** Choose Python 3.10–3.12 in setup (default 3.12). The app detects installed Apple Silicon interpreters from common locations, including Homebrew, python.org, pyenv and Conda. It reuses a detected interpreter to create its isolated environment, or installs the selected version with Homebrew, along with `espeak-ng`. Python 3.7–3.9 and 3.13+ cannot be used for new environments with the current Kokoro package. (If missing, the setup wizard will provide the exact terminal command to install it).
*   **Internet Connection:** Required to set up or update dependencies and download models; completed environments can generate offline.

## 📥 Installation and setup

**Current fork version: 0.5.0.** The [upstream releases](https://github.com/arinltte/KokoroMac/releases/latest) belong to the original project and may not include this fork's features.

### Install a release

1. Download the `KokoroMac` release package from [this fork’s Releases page](https://github.com/DynastyKids/KokoroMac_continue/releases/latest) when it is published. The upstream DMG is also available from the [original Releases page](https://github.com/arinltte/KokoroMac/releases/latest).
2. Open the DMG or extract the ZIP, and drag `KokoroMac.app` to the Applications folder.
3. If macOS blocks an unnotarized copy, open Terminal and run:
   ```bash
   xattr -rd com.apple.quarantine /Applications/KokoroMac.app
   ```
4. Launch the app and follow the setup wizard.

### Build from source

On an Apple Silicon Mac, open `KokoroMac.xcodeproj` in Xcode and build and run the `KokoroMac` scheme. The setup wizard installs the Python dependencies and downloads both models; allow time and disk space for the downloads. Existing installations may be asked to complete setup again for Mandarin support.

To switch Python versions later, open **About → Change Python Version**. The picker identifies detected Python interpreters and marks completed KokoroMac environments as **Ready**. Choosing a ready environment activates it without reinstalling its dependencies or downloading models. **Back to App** returns without switching. A detected interpreter that does not yet have a completed KokoroMac environment is used to create a separate virtual environment and still needs setup.

## 🚀 Getting Started

1. Enter or paste text in **Speech Text**, or choose **Sample Text** below the toolbox to load a sample and its two voices. Loading a sample replaces the current text.
2. Optionally insert a pause from **Speech Toolbox**. Edit its text directly, for example `[breaktime=1.25s]`. The presets insert 0.5, 1, 2, or 5 seconds. For a phoneme override, use the toolbox or syntax such as `[Kokoro](/kˈOkəɹO/)`.
3. Choose a voice and **Speech Speed** (0.5x–1.5x) independently for each player. The speed applies when audio is generated; adjusting it afterward affects the next generation. Set Player 2 to **None** to generate only Player 1.
4. Click **Generate Speech**. Player 1 is generated first and starts playing automatically; Player 2 follows if a voice is selected. Use each waveform to seek and its play button to pause or resume.
5. Click a player's **Download** button to save its WAV file in the macOS Downloads folder. Names follow `yyyy-MM-dd-HH-mm-ss-<voice-id>-<speed>-p1.wav` (or `-p2.wav`), for example `2026-12-13-15-30-00-af_heart-0.8x-p1.wav`. The name records the settings used to generate the audio. An existing file with the same name is not overwritten.

### Sample texts

| Sample | Player 1 | Player 2 |
| :--- | :--- | :--- |
| The Big Bang Theory | `af_heart` | `am_michael` |
| Paraphrasing | `bf_emma` | `bm_george` |
| William Shakespeare | `af_sarah` | `bm_fable` |

Selecting a sample keeps the current player speeds; adjust them before generating if needed.

## Command-line usage

After completing the setup wizard, run the executable inside the app bundle:

```bash
/Applications/KokoroMac.app/Contents/MacOS/KokoroMac --help
/Applications/KokoroMac.app/Contents/MacOS/KokoroMac --list-speakers
/Applications/KokoroMac.app/Contents/MacOS/KokoroMac -s af_heart -l en -o speech.wav "Hello, world."
/Applications/KokoroMac.app/Contents/MacOS/KokoroMac --speaker bf_emma --lang en-gb --content "Hello!" --output british.wav
/Applications/KokoroMac.app/Contents/MacOS/KokoroMac -l zh -s zf_001 -o chinese.wav "你好，世界。"
```

The final positional argument or `--content` supplies the text. Output defaults to `output.wav`; use `--force` to replace an existing file. Models and voices are loaded from the local cache with Hugging Face offline mode enabled. The default language is American English; a British or Mandarin speaker selects the corresponding language when `--lang` is omitted. `--help` lists all options and supported language codes. Mandarin uses the separate Kokoro v1.1-zh model and `misaki[zh]`, downloaded during setup or upgrade. Japanese still requires the optional `misaki[ja]` dependency. Existing users need to run the setup wizard once after updating.

## 🔒 Data & Privacy

KokoroMac respects your privacy. All processing happens locally. No telemetry, no cloud APIs.

| Location | Contents |
| :--- | :--- |
| `~/.KokoroMac/Python3XX` | Isolated virtual environment and pip packages for the selected Python version (for example, `Python311`). |
| `~/.KokoroMac/Cache` | Hugging Face cache containing the English and Mandarin model weights and voices. |
| `~/.KokoroMac/Temp` | Temporary generated `.wav` files (auto-cleaned on app launch). |
| `~/.KokoroMac/server.py` | The local FastAPI backend script that bridges the Swift UI with the Python TTS engine. |

## Uninstallation

To completely remove KokoroMac and all downloaded AI models/dependencies, run:
```bash
rm -rf /Applications/KokoroMac.app
rm -rf ~/.KokoroMac
```

## 🤝 Contributing

Contributions are welcome. Whether it's a bug report, a feature suggestion, a documentation improvement, or a pull request — all are appreciated.

To contribute:
1.  Fork the repository.
2.  Create a feature branch: `git checkout -b feature/your-feature-name`
3.  Commit your changes with a clear message.
4.  Open a pull request against `main` with a description of what you changed and why.

To report a bug or request a feature, open an [issue](https://github.com/DynastyKids/KokoroMac_continue/issues). Please include your macOS version and steps to reproduce for bug reports.

## 📜 License

Distributed under the MIT License. See [LICENSE.txt](LICENSE.txt) for more information.

<p align="center">
  <i>Logo by GUMO · https://www.instagram.com/gumoooo._/</i>
</p>

<p align="center">
  <i>Developed by <a href="https://github.com/arinltte">arinltte</a> · Forked and enhanced by <a href="https://github.com/DynastyKids">Wentworth G</a></i>
</p>
