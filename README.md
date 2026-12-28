# RoadLoader Hub · 长途旅行 MOD 仓库

[浏览和下载 MOD](https://dengjunhe.github.io/RoadLoaderHub/) · [上传 MOD](https://dengjunhe.github.io/RoadLoaderHub/#upload) · [下载 Windows 加载器](https://dengjunhe.github.io/RoadLoaderHub/files/RoadLoader-1.2.1-win64.zip) · [投稿与反馈](https://github.com/dengjunhe/RoadLoaderHub/issues)

![RoadLoader 公路主题](docs/assets/desert.webp)

这是面向《The Long Drive》Steam **new-test** 分支的非官方玩家仓库。适用 Windows x64、Godot 4.8。已在 Build 27709497 的隔离副本中测试。旧版 Unity DLL、BepInEx 插件不兼容。

## 开始使用

1. 关闭游戏、备份存档，完整解压 [RoadLoader 1.2.1](https://github.com/dengjunhe/RoadLoaderHub/releases/tag/v1.2.1)，确保 RoadLoader.exe 与 TheLongDrive.exe 在同一目录。
2. 运行 RoadLoader.exe，点击「启用加载器」。从「在线仓库」下载安装，或把本站下载的 MOD ZIP 拖进管理器。
3. 确认来源可信后，勾选 MOD 和需要的依赖。下次从 Steam 启动时生效，游戏中按 **F8** 查看加载状态。

MOD 能以当前账户的权限运行脚本。哈希校验只帮助核对文件，不能保证内容安全。建议先在单人模式测试，联机兼容性未经验证。要恢复原版，从管理器停用加载器。

## 随仓库发布的示例

| MOD | 功能 | 快捷键 | 源码 |
| --- | --- | --- | --- |
| [帧率显示](https://dengjunhe.github.io/RoadLoaderHub/files/road.fps-1.0.0.zip) | 左上角显示 FPS，加载器已附带 | F7 | [road.fps](examples/road.fps) |
| [公路时钟](https://dengjunhe.github.io/RoadLoaderHub/files/road.clock-1.0.0.zip) | 右上角显示电脑本地时间 | F6 | [road.clock](examples/road.clock) |
| [中心准星](https://dengjunhe.github.io/RoadLoaderHub/files/road.reticle-1.0.0.zip) | 高对比度中心标记 | F5 | [road.reticle](examples/road.reticle) |

## 分享作品

[打开上传页](https://dengjunhe.github.io/RoadLoaderHub/#upload)，选 ZIP 检查格式，填写分类和简介。登录 GitHub 后，**将同一 ZIP 附到自动生成的 Issue 正文中**，等待附件上传完成再提交。单独选择文件只会在浏览器里检查，不会自动发布。

投稿内容和附件公开。请勿放入凭据、私人文件或无权分发的资源。仓库维护者审核后才会更新下载列表。不要直接运行待审附件。

- [投稿指南](CONTRIBUTING.md)
- [审核、更新、下架与本地测试](MAINTAINERS.md)
- [JSON 目录](https://dengjunhe.github.io/RoadLoaderHub/catalog.json)
- [加载器源码与构建脚本](loader/)
- [提交问题或报告不当内容](https://github.com/dengjunhe/RoadLoaderHub/issues/new)

维护者 [Dengjunhe · B 站主页](https://space.bilibili.com/323900695?spm_id_from=333.1007.0.0) · 插图为 AI 辅助创作的功能示意，非游戏截图。
