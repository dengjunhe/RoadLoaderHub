# RoadLoader Hub · 长途旅行 MOD 仓库

[浏览和下载 MOD](https://dengjunhe.github.io/RoadLoaderHub/) · [开发插件](https://dengjunhe.github.io/RoadLoaderHub/develop/) · [上传 MOD](https://dengjunhe.github.io/RoadLoaderHub/#upload) · [下载 Windows 加载器](https://dengjunhe.github.io/RoadLoaderHub/files/RoadLoader-1.5.0-win64.zip) · [投稿与反馈](https://github.com/dengjunhe/RoadLoaderHub/issues)

[![《长途旅行》实机截图，车顶用万物固定装上了木箱和油桶](docs/assets/road-trip.webp)](https://dengjunhe.github.io/RoadLoaderHub/)

这是面向《The Long Drive》Steam **new-test** 分支的非官方玩家仓库。适用 Windows x64、Godot 4.8。已在 Build 27709497 的隔离副本中测试。旧版 Unity DLL、BepInEx 插件不兼容。

## 使用许可

© 2026 Dengjunhe · [MIT + NO CLAUDE（MITNC-1.0）全文](LICENSE) · [上游原文](https://github.com/the-shop/mitnc/blob/v1.0/LICENSE)

这里的 **NC 指 No Claude**。除第 2 条列明的排除方外，个人和企业可以使用、修改、分发和销售本项目的原创内容。分发时须保留版权声明、许可声明和第 2 条，衍生作品也须延续该条限制。

- **谁被排除？** Anthropic 及其关联方、代表它们行事的人员，以及为其利益运行的相关系统等。不得向排除方转授权、转让、出售或明知而提供作品及其衍生成果。
- **个人能用 Claude 辅助开发吗？** 独立用户为自己的目的开发 MOD、没有代表 Anthropic 行事时，可以自行选择工具。这不授予 Anthropic 保留作品、用其训练或评测模型等权利。

协议仅适用于 Dengjunhe 有权授权的内容。游戏本体、第三方素材和移植 MOD 的原作仍按各自许可处理。

新投稿和版本更新必须采用 [MITNC-1.0（No Claude）](LICENSE)。SDK 1.5.0 按作者署名和当前年份自动附带 LICENSE，可展开协议预览核对。手动打包时，可在[投稿页](https://dengjunhe.github.io/RoadLoaderHub/#upload)填写实际版权人，生成 LICENSE，放在 mod.json 同级再打包。详见[投稿指南](CONTRIBUTING.md)。历史版本保留原许可，仅在本机使用的 MOD 不受投稿规则限制。

## 开始使用

1. 关闭游戏、备份存档，完整解压 [RoadLoader 1.5.0](https://github.com/dengjunhe/RoadLoaderHub/releases/tag/v1.5.0)，确保 RoadLoader.exe 与 TheLongDrive.exe 在同一目录。
2. 运行 RoadLoader.exe，点击「启用加载器」。从「在线仓库」下载安装，或把本站下载的 MOD ZIP 拖进管理器。
3. 确认来源可信后，勾选 MOD 和需要的依赖。下次从 Steam 启动时生效，游戏中按 **F8** 查看加载状态。

MOD 能以当前账户的权限运行脚本。哈希校验只帮助核对文件，不能保证内容安全。建议先在单人模式测试，联机兼容性未经验证。要恢复原版，从管理器停用加载器。

## 在网页上找 MOD

打开[网页版仓库](https://dengjunhe.github.io/RoadLoaderHub/)，按 `/` 开始搜索。可以输入名称、ID、作者、移植者或快捷键，也可以用空格组合关键词，例如 `runden 车流`。按 Esc 清空搜索。

点标题或封面看详情，再点实机图放大。详情里可以复制分享链接和 ZIP 的 SHA-256。右上角的太阳或月亮可以切换外观。网格或列表偏好、外观和[我的收藏](https://dengjunhe.github.io/RoadLoaderHub/#saved)仅保存在当前浏览器。

## 在启动器里逛仓库

按 **Ctrl + 2** 切到「在线仓库」，按 **Ctrl + 1** 切回「我的 MOD」。也能运行 `RoadLoader.exe --hub` 直接进入仓库。

- 按名称、ID、作者、移植者和快捷键搜索，支持分类、安装状态、收藏筛选及排序。点标题或封面查看详情、依赖和来源，再点实机图可放大。
- 点「下载安装」后默认关闭。点「去勾选」管理该 MOD，或在详情页核对后启用。已有同名目录会保留。
- 首次同步后可离线查看目录和已缓存的截图。联网按 F5 刷新后再安装。星标保存在当前安装目录，不与浏览器收藏同步。
- 「投稿 MOD」在本机预检 ZIP 并生成草稿。浏览器打开 GitHub 后，由投稿者检查附件并提交。

## 简体中文汉化

[长途旅行 · 简体中文](https://dengjunhe.github.io/RoadLoaderHub/#mod/road.zh-cn) 由 [Dengjunhe](https://space.bilibili.com/323900695?spm_id_from=333.1007.0.0) 制作。涵盖主菜单、设置、存读档、角色、物品栏、液体信息、镜头轮盘和常用交互提示。可在操作设置中用中文搜索按键。

在 RoadLoader 的「在线仓库」搜索「简体中文」，点击「下载安装」，返回「我的 MOD」勾选后启动游戏。按 **Ctrl + F10** 可临时切换中英文。需要支持 API v1 的加载器和 Steam new-test 分支。

[下载汉化 ZIP](https://dengjunhe.github.io/RoadLoaderHub/files/road.zh-cn-1.0.1.zip) · [查看源码、词库和兼容说明](examples/road.zh-cn/)

## 写出第一个插件

打开 [中文教程和插件编辑器](https://dengjunhe.github.io/RoadLoaderHub/develop/)，或在 RoadLoader 1.5.0 中点「开发插件」。选「旅途问候」，填写你的 ID 和作者名，修改 `greet()` 里的问候语，点击「下载插件 ZIP」。把生成的 ZIP 拖进管理器，勾选后重启游戏。进入单机世界，按 **Alt+H** 查看自己的提示。

| 模板源码 | 学习内容 | 直接试用 |
| --- | --- | --- |
| [旅途问候](examples/demo.hello/main.gd) | 注册快捷键、显示提示、保存计数 | [下载 ZIP](https://dengjunhe.github.io/RoadLoaderHub/develop/samples/demo.hello.zip) · Alt+H |
| [坐标面板](examples/demo.position/main.gd) | 监听世界切换、读取玩家、更新界面 | [下载 ZIP](https://dengjunhe.github.io/RoadLoaderHub/develop/samples/demo.position.zip) · Alt+P |
| [帧率联动](examples/demo.fpslink/main.gd) | 声明依赖、访问其他插件，需勾选 `road.fps` | [下载 ZIP](https://dengjunhe.github.io/RoadLoaderHub/develop/samples/demo.fpslink.zip) · Alt+L |

在 `_ready()` 中用 `get_meta("road_api")` 取得 API v1。需要玩家节点时请监听 `world_entered`。旧插件无需修改。[从零编写和调试](DEVELOPING.md) · [查阅全部接口](https://dengjunhe.github.io/RoadLoaderHub/develop/#api) · [下载离线开发套件](https://dengjunhe.github.io/RoadLoaderHub/files/RoadLoader-SDK-1.5.0.zip)

## 单机玩法移植

按 [TLD Workshop 旧版下载排行](https://tldworkshop.com/Mods?target=unity-stable&Sort=DownloadsDesc&size=12&p=1) 选取三款作品。均使用 GDScript 独立实现，不包含旧版插件代码、DLL 或游戏素材。各包功能范围和旧版差异见下方使用说明。

| 作品与说明 | 原作者 | 移植者 | 快捷键 |
| --- | --- | --- | --- |
| [M-ultiTool · 多功能工具箱](https://dengjunhe.github.io/RoadLoaderHub/#mod/road.multitool) | [M-](https://tldworkshop.com/mods/m-ultitool?target=unity-stable) | Dengjunhe | Alt+M |
| [AI Traffic · 公路车流](https://dengjunhe.github.io/RoadLoaderHub/#mod/road.ai-traffic) | [runden](https://tldworkshop.com/mods/ai-traffic?target=unity-stable) | Dengjunhe | Alt+J |
| [Attach EVERYTHING · 万物固定](https://dengjunhe.github.io/RoadLoaderHub/#mod/road.attach-everything) | [Kuri](https://tldworkshop.com/mods/attach-everything?target=unity-stable) | Dengjunhe | Alt+K |

[工具箱说明](examples/road.multitool/README.md) · [车流说明](examples/road.ai-traffic/README.md) · [万物固定说明](examples/road.attach-everything/README.md)

## 随仓库发布的示例

| MOD | 功能 | 快捷键 | 源码 |
| --- | --- | --- | --- |
| [帧率显示](https://dengjunhe.github.io/RoadLoaderHub/files/road.fps-1.0.0.zip) | 左上角显示 FPS，加载器已附带 | F7 | [road.fps](examples/road.fps) |
| [公路时钟](https://dengjunhe.github.io/RoadLoaderHub/files/road.clock-1.0.0.zip) | 右上角显示电脑本地时间 | F6 | [road.clock](examples/road.clock) |
| [中心准星](https://dengjunhe.github.io/RoadLoaderHub/files/road.reticle-1.0.0.zip) | 高对比度中心标记 | F5 | [road.reticle](examples/road.reticle) |

## 分享作品

[打开上传页](https://dengjunhe.github.io/RoadLoaderHub/#upload)，选择一个不超过 **100 MB** 的 ZIP，在浏览器里检查格式，填写分类和简介。25 MB 以内可直接将同一 ZIP 拖入 GitHub 投稿单。更大的文件请先发布到自己的公开 GitHub Release，在上传页粘贴对应 ZIP 的下载链接。详细步骤见 [投稿指南](CONTRIBUTING.md)。

压缩包按 100 MiB（104,857,600 字节）计，解压后上限 256 MiB。请使用 RoadLoader 1.3.1 或更高版本获取完整目录。旧版仍能浏览兼容的作品。

投稿内容和附件公开。请勿放入凭据、私人文件或无权分发的资源。仓库维护者审核后才会更新下载列表。不要直接运行待审附件。

- [投稿指南](CONTRIBUTING.md)
- [审核、更新、下架与本地测试](MAINTAINERS.md)
- [完整 JSON 目录](https://dengjunhe.github.io/RoadLoaderHub/catalog-v2.json) · [旧版兼容目录](https://dengjunhe.github.io/RoadLoaderHub/catalog.json)
- [加载器源码与构建脚本](loader/)
- [提交问题或报告不当内容](https://github.com/dengjunhe/RoadLoaderHub/issues/new)

维护者 [Dengjunhe · B 站主页](https://space.bilibili.com/323900695?spm_id_from=333.1007.0.0) · 首页横幅和 MOD 详情均采用游戏实机截图。横幅中车顶的木箱和油桶用[万物固定](https://dengjunhe.github.io/RoadLoaderHub/#mod/road.attach-everything)装载。
