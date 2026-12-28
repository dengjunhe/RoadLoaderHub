# RoadLoader 1.2.1

[下载编译好的 Windows 版本](https://github.com/dengjunhe/RoadLoaderHub/releases/tag/v1.2.1) 或从源码构建。此目录仅包含加载器源码、美术素材和构建工具。打包脚本还需要仓库提供的帧率示例。

在本目录的 PowerShell 窗口中运行以下命令。使用 Windows 自带的 .NET Framework 4.8 和 Python 3。

```powershell
New-Item -ItemType Directory -Path Mods -Force
Copy-Item ../examples/road.fps Mods/ -Recurse -Force
./RoadLoader/src/build.ps1
python RoadLoader/src/package.py
```

解压生成的 ZIP 到游戏目录。更多说明请见 [使用说明](RoadLoader/README.txt)。
