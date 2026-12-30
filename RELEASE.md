# RoadLoader 1.3.1 · 100 MB MOD 支持

[浏览 MOD](https://dengjunhe.github.io/RoadLoaderHub/) · [上传 MOD](https://dengjunhe.github.io/RoadLoaderHub/#upload) · [插件开发](https://dengjunhe.github.io/RoadLoaderHub/develop/) · [投稿说明](https://github.com/dengjunhe/RoadLoaderHub/blob/main/CONTRIBUTING.md)

## 文件大小与投稿

网页投稿和管理器导入支持最大 **100 MB** 的 MOD ZIP，按 100 MiB（104,857,600 字节）计。解压后不得超过 256 MiB。网上投稿最多 512 项，本地导入最多 4096 项。

- **25 MB 以内**，网页预检后将同一个 ZIP 拖进 GitHub 投稿单，待附件上传完再提交。
- **超过 25 MB**，将 ZIP 上传至自己的公开 GitHub Release，在投稿页填写该文件的下载链接。网页会将链接和校验值写进投稿单。[GitHub 的附件限制](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/attaching-files)

维护者审核后，玩家从 RoadLoaderHub 下载核准的 ZIP。管理器显示进度，检查大小、SHA-256 和清单。若 GitHub Release 下载失败且域名只指向回环地址，管理器会使用本机配置的 DNS 重试，仍验证原域名的 HTTPS 证书。新 MOD 默认关闭。旧版加载器仍能浏览适合其下载限制的目录，完整目录请使用 1.3.1 或更新版本。

## 安装或升级

关闭游戏和管理器，备份存档与自行修改的示例，完整解压 `RoadLoader-1.3.1-win64.zip` 到 `TheLongDrive.exe` 所在目录。升级保留 `override.cfg`、`RoadLoader/enabled.txt` 和已有 MOD。首次安装请运行 `RoadLoader.exe` 并点击「启用加载器」。

插件接口仍为 API v1，旧插件无需修改。加载器已含离线开发套件。只看教程也可以单独下载 `RoadLoader-SDK-v1.zip`，解压后打开 `index.html`。

适用于 Windows x64 的 Steam **new-test** 分支，Godot 4.8。非官方工具，安装包未签名。只启用可信代码，建议在单人模式测试。联机兼容性未经验证。

## SHA-256

| 文件 | 校验值 |
| --- | --- |
| RoadLoader-1.3.1-win64.zip | `39c2709fb889217af9fcc616929ed92dc32010d5647c20f452dc49dbba008d24` |
| RoadLoader-SDK-v1.zip | `72224ec973fc88d181f98115fec6326f5a7c55812d8a9d52f42904461c9d1333` |

加载器作者 [Dengjunhe · B 站主页](https://space.bilibili.com/323900695?spm_id_from=333.1007.0.0)
