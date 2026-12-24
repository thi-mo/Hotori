# Hotori

> **非公式アプリです。** Meta の公式製品ではなく、Meta による承認や支援は受けていません。「Muse Glimmer」は Meta のモデルです。

![Hotori のチャット画面](docs/screenshot.png)
Muse Glimmer 1.5 を RTX 4090 で動かす Windows アプリです（llama.cpp + 日本語チャット画面）。


## 動作環境
- Windows（64bit）、Microsoft Edge
- NVIDIA RTX 4090（VRAM 24GB）、システムRAM 30GB を想定
- 空き容量: 使うPCは約22GB、ビルドするPCは約40GB（いずれも概算）

## ビルドに必要なもの
- Visual Studio 2022（C++ によるデスクトップ開発、CMake ツール）
- CUDA Toolkit / Git / CMake / Ninja
- Inno Setup 7（64bit版を推奨。6でも可）

    winget install -e --id JRSoftware.InnoSetup.7 --source winget -i

## ファイル構成
| ファイル | 役割 |
|---|---|
| `build.ps1` | llama.cpp のビルドとインストーラー作成 |
| `launcher.ps1` | モデル取得とサーバー起動 |
| `setup.iss` | インストーラー定義 |
| `web/index.html` | 日本語チャット画面 |

## ビルド手順
**通常の PowerShell では `cl.exe` が見つからず失敗します。** スタートメニューの「x64 Native Tools Command Prompt for VS 2022」（x86 ではなく x64）を開き、`powershell` と入力してから、このフォルダに移動して実行します。

    where.exe cl

`...\Hostx64\x64\cl.exe` が表示されれば準備完了です。

    powershell -ExecutionPolicy Bypass -File .\build.ps1

成功すると `Output\HotoriSetup.exe` ができます。

**セキュリティ:** `build.ps1` は PR #35153 のコミットを土台に #35154 をマージし、両方のコミットIDを固定しています。コードの安全性をレビュー済みという意味ではありません。サーバーは `--cors-origins localhost` で他サイトからのアクセスを制限します。

## 使い方
初回起動時にモデルをダウンロードします（約20GB、Vision は追加で約2GB）。ダウンロードしたファイルのハッシュは自動では確認しません。

| モード | コンテキスト | 用途 |
|---|---|---|
| Fast | 32K | 通常の会話 |
| Long context | 128K | 長文、コーディングエージェント |
| Vision | 32K | 画像入力 |

終了するときは**黒いウィンドウを閉じて**ください。会話履歴は保存されません。

## VS Code（Cline）から使う
Long context で起動し、次を設定します。

- API Provider: `OpenAI Compatible`
- Base URL: `http://127.0.0.1:8080/v1`
- API Key: `%LOCALAPPDATA%\GlimmerApp\api-key.txt` の中身
- Model ID: `Muse-Glimmer-1.5-30B-INT4-Q4_K.gguf`
- Context Window: `131072`

## APIキー
初回起動時にランダムなキーを `%LOCALAPPDATA%\GlimmerApp\api-key.txt` に作ります。自分で決める場合は、英数字・`-`・`_` で16文字以上に書き換えて再起動してください。このファイルは他人に渡さないでください。

## 困ったとき
| 症状 | 対処 |
|---|---|
| `fatal error C1001`（内部コンパイラ エラー） | Visual Studio Installer で最新に更新し、`llama.cpp\build` を削除して再実行（MSVC 14.35 で発生を確認） |
| `lzma: ... Access violation` | `setup.iss` を `lzma2/normal`、`SolidCompression=no`、`LZMAUseSeparateProcess=yes` にする |
| `Cannot find compiler 'cl.exe' in PATH` | 上の「x64 Native Tools」の画面を使う。`llama.cpp\build` フォルダを削除して再実行 |
| `unsupported Microsoft Visual Studio version` | CUDA と Visual Studio のコンパイラのバージョンが合っていない可能性。両方のバージョンを確認する |
| メモリ不足 | 他のGPUアプリを閉じる。`launcher.ps1` の `131072` を `65536` に下げる |
| PR のマージで失敗 | `llama.cpp` フォルダを削除して再実行。直らなければログを確認（コミットは固定済み） |
| ポート 8080 が使用中 | `launcher.ps1` の `$Port` を変更（Cline の URL も合わせる） |

## アンインストール
先にアプリを終了してください。途中でモデルを削除するか選べます。保存先は `%LOCALAPPDATA%\GlimmerApp\models` です。

## ライセンス
このリポジトリのコードは [MIT License](LICENSE) です。llama.cpp、モデル、NVIDIA と Microsoft のランタイムには、それぞれのライセンスや利用条件が適用されます。
