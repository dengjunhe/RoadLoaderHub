# RoadLoader 1.5.0

[下载编译好的 Windows 版本](https://github.com/dengjunhe/RoadLoaderHub/releases/tag/v1.5.0) 或从源码构建。此目录仅包含加载器源码、美术素材和构建工具。打包时需要仓库中的帧率示例、docs/develop 和 docs/assets。写插件只需打开 [插件开发指南](../DEVELOPING.md)，无需编译加载器。

在本目录的 PowerShell 窗口中运行以下命令。使用 Windows 自带的 .NET Framework 4.8 和 Python 3.10 或以上版本。

```powershell
New-Item -ItemType Directory -Path Mods -Force
Copy-Item ../examples/road.fps Mods/ -Recurse -Force
./RoadLoader/src/build.ps1
python RoadLoader/src/package.py
```

将 `RoadLoader-1.5.0-win64.zip` 完整解压到游戏目录。另一个产物 `RoadLoader-SDK-1.5.0.zip` 供单独分发，解压后打开 `index.html` 即可。启动器默认打开本地页，可用 `RoadLoader.exe --hub` 直接进入仓库。更多说明请见 [使用说明](RoadLoader/README.txt)。

© 2026 Dengjunhe · [MIT + NO CLAUDE（MITNC-1.0）](../LICENSE) · 非排除方可商用，分发时须保留版权声明、许可声明和第 2 条。
