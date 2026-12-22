# Brotzeit 开发与打包

用 Godot 4.8 标准版打开 `Spiel/project.godot`，按 F5 运行。游戏直接读取仓库里的图片和音频，开发时无需重新生成资源。

## 构建

将 [Godot 4.8 官方导出模板](https://godotengine.org/download/archive/4.8-stable/) 解压，在仓库根目录创建 `local/export/`。放入目标系统的模板，另放入 [Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc) 可变字体和许可，分别命名为 `NotoSansSC.ttf` 和 `NotoSansSC-OFL.txt`。

| 目标 | 模板文件 | 构建命令 |
| --- | --- | --- |
| macOS 通用版 | `macos.zip` | `bash tools/share.sh --macos-only` |
| Windows x64 | `windows_release_x86_64.exe` | `bash tools/share.sh --windows-only` |
| Linux x86-64 | `linux_release.x86_64` | `bash tools/share.sh --linux-only` |

在 macOS 上运行 `bash tools/share.sh` 会在 `build/` 下生成三个分开的 ZIP。仅刷新本机的 `Brotzeit.app` 可执行 `bash macos/build.sh`。Mac 构建需要 Xcode 命令行工具，采用本地签名，未公证。可用环境变量 `GODOT` 指定引擎路径。版本号取自 `Spiel/project.godot`。更新版本时同步递增 `macos/Info.plist` 中的构建号。

玩家用的 ZIP 包含独立运行时、游戏数据和第三方许可。发布时将三个 ZIP 上传到同一版本的 Releases，构建物和导出模板留在 Git 之外。

## 资源

主菜单使用固定的预渲染画面，游戏运行时无需 Blender。要重新生成画面，可在仓库根目录执行 `blender -b --factory-startup -P tools/title_scene.py -- final`（Blender 5，Cycles）。

主菜单循环播放《Der letzte Schnitt》，进入游戏时立即停止。工作台播放《Frühschicht》。点主菜单右上角的音符或暂停页的「背景音乐」即可单独开关音乐。工作台上的扬声器和 M 键控制全部声音。声音设置和语言偏好一样独立于本局进度。

两首曲子的音频已随游戏提供。如需重新合成，在仓库根目录执行 `mkdir -p local && c++ -std=c++17 -O3 tools/music.cpp -o local/music && ./local/music`，会覆盖 `Spiel/audio/letzter_schnitt.wav` 和 `Spiel/audio/fruehschicht.wav`。

## 验证

在仓库根目录运行以下命令，使用独立测试存档。

```sh
godot --headless --path Spiel -- --verify
godot --headless --path Spiel -- --verify --album
```
