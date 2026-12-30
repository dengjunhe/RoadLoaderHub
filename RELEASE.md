# RoadLoader 1.4.1 · 放宽 MOD 投稿的资源格式限制

[浏览 MOD](https://dengjunhe.github.io/RoadLoaderHub/) · [网页投稿](https://dengjunhe.github.io/RoadLoaderHub/#upload) · [插件开发](https://dengjunhe.github.io/RoadLoaderHub/develop/) · [投稿说明](https://github.com/dengjunhe/RoadLoaderHub/blob/main/CONTRIBUTING.md)

## 投稿变化

- 网页和启动器不再按资源扩展名拒绝投稿。模型、贴图、自定义数据和无后缀文件都可以保留原名，例如 `assets/model/173_2.b3d`。遇到过「不支持的文件类型」提示的作者可以直接重试原 ZIP。
- 资源随 MOD 一起分发，审核重打包时保留相对路径和文件内容。游戏中如何读取模型仍由插件和游戏决定。
- 外层仍提交一个 ZIP，须包含 `mod.json` 和非空的 `main.gd`。保留路径、完整性、可执行程序内容检查及人工审核。新安装的 MOD 默认关闭。

## 安装或升级

关闭游戏和启动器，备份存档及改动过的示例，将 `RoadLoader-1.4.1-win64.zip` 解压到 `TheLongDrive.exe` 所在目录。保留原有 MOD、`override.cfg` 和 `RoadLoader/enabled.txt`。首次使用请运行 `RoadLoader.exe`，点「启用加载器」。在主窗口按 **Ctrl + 2** 打开在线仓库。

适用于 Windows x64、Steam new-test 和 Godot 4.8。插件接口保持 API v1，安装包已含开发套件。非官方工具，安装包未签名。请只启用可信来源的脚本。

## 投稿上限

ZIP 最多 100 MiB（104,857,600 字节），最多 512 项，解压后最多 256 MiB。25,000,000 字节以内可附到 GitHub 投稿单。更大的包请提供公开 GitHub Release 的 ZIP 直链。

## SHA-256

| 文件 | 校验值 |
| --- | --- |
| RoadLoader-1.4.1-win64.zip | `f00bb0e861dae6f29fa49013aefccb7fa5aec68fe79f792ae04e90e20f78f952` |
| RoadLoader-SDK-v1.zip | `45ecced4d084f25d6ee28d2b9a8a2cfd8126057c7632395f4370592c4a37b711` |

加载器作者 [Dengjunhe · B 站主页](https://space.bilibili.com/323900695?spm_id_from=333.1007.0.0)