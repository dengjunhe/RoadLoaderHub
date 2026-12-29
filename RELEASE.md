# RoadLoader 1.2.2 · 三款单机玩法移植

[浏览仓库](https://dengjunhe.github.io/RoadLoaderHub/) · [提交作品](https://dengjunhe.github.io/RoadLoaderHub/#upload)

## 新增 MOD

| 作品与说明 | 原作者 | 移植者 | 快捷键 |
| --- | --- | --- | --- |
| [M-ultiTool · 多功能工具箱](https://dengjunhe.github.io/RoadLoaderHub/#mod/road.multitool) | [M-](https://tldworkshop.com/mods/m-ultitool?target=unity-stable) | Dengjunhe | Alt+M |
| [AI Traffic · 公路车流](https://dengjunhe.github.io/RoadLoaderHub/#mod/road.ai-traffic) | [runden](https://tldworkshop.com/mods/ai-traffic?target=unity-stable) | Dengjunhe | Alt+J |
| [Attach EVERYTHING · 万物固定](https://dengjunhe.github.io/RoadLoaderHub/#mod/road.attach-everything) | [Kuri](https://tldworkshop.com/mods/attach-everything?target=unity-stable) | Dengjunhe | Alt+K |

进入单机世界后使用快捷键。Alt+Shift+J 循环切换车流密度，Ctrl+Alt+J 清理临时车辆。手持物品对准表面按 Alt+K 固定，空手对准已固定物品按 Alt+K 解除，Alt+Shift+K 撤销。

这三款由 GDScript 独立实现，保留旧版玩法和原作者信息，不包含原作 DLL、源代码或游戏资源。功能与 Unity 版有差异，详细范围见各包 README。工具箱尚未包含无敌、UFO 和独立变速箱调校等功能。

## 安装与升级

仅适用于 Windows x64 的《The Long Drive》Steam **new-test** 分支，测试版本为 Build 27709497，Godot 4.8。

1. 关闭游戏，备份存档。下载 **RoadLoader-1.2.2-win64.zip**，完整解压到 TheLongDrive.exe 所在目录。升级保留 override.cfg、RoadLoader/enabled.txt 和已有 MOD。
2. 打开 RoadLoader.exe 启用加载器。在「在线仓库」单独下载安装想要的 MOD，或者导入 ZIP。安装包只附带帧率示例。
3. 确认来源可信后手动勾选，重新启动游戏，按 F8 查看加载状态。

本版管理器在本地列表、搜索和在线目录中增加移植者信息，安装时核对文件 SHA-256、原作者、移植者、原作信息和依赖。非官方软件，未签名。仅启用可信脚本。

加载器 ZIP SHA-256 `547657752d7c7705c9ade60325f8ecdd55f6dd7a706c6b38c67b0aab696291ad`

加载器作者 [Dengjunhe](https://space.bilibili.com/323900695?spm_id_from=333.1007.0.0)
