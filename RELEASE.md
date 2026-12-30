# RoadLoader 1.4.0 · 启动器内置 MOD 仓库

[浏览 MOD](https://dengjunhe.github.io/RoadLoaderHub/) · [网页投稿](https://dengjunhe.github.io/RoadLoaderHub/#upload) · [插件开发](https://dengjunhe.github.io/RoadLoaderHub/develop/) · [投稿说明](https://github.com/dengjunhe/RoadLoaderHub/blob/main/CONTRIBUTING.md)

## 新功能

- 在主窗口切换「我的 MOD」和「在线仓库」。按 **Ctrl + 1** 回本地，按 **Ctrl + 2** 打开仓库。窗口较小时自动切换到紧凑列表。
- 搜索名称、作者、移植者、ID 和快捷键。按分类、安装状态或星标筛选，支持按日期、名称、体积排序。
- 仓库卡片使用实机截图、功能提示和快捷键。点标题查看原作者、移植者、依赖和校验值，点击截图放大。未配图时仅显示作品信息。
- 点「下载安装」查看进度或取消。下载完成后默认关闭。点「去勾选」或在详情页确认启用。已有同名目录不会被覆盖。
- 首次同步后可离线查看缓存目录与图片，联网按 F5 刷新再安装。星标和缓存保存在当前安装目录的 `RoadLoader/Hub` 内。
- 「投稿 MOD」在本机预检 ZIP，读取包内 ID、署名和版本，计算 SHA-256 并生成草稿。最后在 GitHub 核对并提交。启动器不会自动发布文件。

## 安装或升级

关闭游戏和管理器，备份存档和自行修改的示例，将 `RoadLoader-1.4.0-win64.zip` 完整解压到 `TheLongDrive.exe` 所在目录。保留原有 `override.cfg`、`RoadLoader/enabled.txt` 和 MOD。首次使用请运行 `RoadLoader.exe`，点「启用加载器」。需要直接打开仓库可运行 `RoadLoader.exe --hub`。

支持 Windows x64、Steam **new-test** 分支和 Godot 4.8。插件接口保持 API v1。开发套件已包含在安装包里。非官方工具，安装包未签名。SHA-256 和清单核对用于确认文件一致性。仅启用可信脚本，建议先在单机测试并备份存档。未验证联机兼容性。

## 投稿上限

ZIP 最大 100 MB，按 100 MiB（104,857,600 字节）计，解压后最大 256 MiB。25,000,000 字节以内可附到 GitHub 投稿单。更大的包请先放入公开的 GitHub Release，再填写 ZIP 直链。投稿内容公开，由维护者审核上架。

## SHA-256

| 文件 | 校验值 |
| --- | --- |
| RoadLoader-1.4.0-win64.zip | `4b6019c3a9bd8a6a6587e27fe2dc87f83dbf6c43b58cd85709d2149a65ebe634` |
| RoadLoader-SDK-v1.zip | `4d06077fbfc5dcafd9f08e3256496e6d33365bebcef696d80e725bacdc65b589` |

加载器作者 [Dengjunhe · B 站主页](https://space.bilibili.com/323900695?spm_id_from=333.1007.0.0)
