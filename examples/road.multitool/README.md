# M-ultiTool · 多功能工具箱

**原作者：M-** · [TLD Workshop 原作 v4.0.1](https://tldworkshop.com/mods/m-ultitool?target=unity-stable)

**移植者：Dengjunhe** · RoadLoader 版 v1.0.0

这是面向 Steam《The Long Drive》new-test 分支的非官方单机玩法移植，使用 GDScript 独立实现。原作者署名指向旧版作品。本包不含旧版 DLL、原插件源码、美术资源或游戏文件。

## 安装

关闭游戏，备份存档。在 [RoadLoader Hub](https://dengjunhe.github.io/RoadLoaderHub/#mod/road.multitool) 下载安装包，导入 RoadLoader 后手动勾选本 MOD。下次启动时按 F8 查看加载状态。适配 Godot 4.8，测试使用 Build 27709497。无需其他 MOD。联机和游戏菜单中停用。

## 单机使用

按 **Alt+M** 打开工具箱，再按一次或按 **Esc** 返回游戏。面板打开期间暂停游戏。输入法占用快捷键时，可切换到英文输入。新版游戏已使用 F1，移植版使用独立快捷键。

| 页面 | 可以做什么 |
| --- | --- |
| 物品生成 | 按分类、中文关键词或英文型号搜索。双击或选中后生成。支持车辆、零件、容器、生物和出生点房屋等游戏已有项目。 |
| 车辆养护 | 选择附近车辆，调整四档车况、选色喷漆、扶正、补充燃油、机油和冷却液。先选择车况再点左下角确认，锈蚀表面建议先翻新。单项补液可选加满、0.5、1 或 5 升。 |
| 性能调校 | 调整发动机输出、最高车速、转向角、轮胎抓地力和制动力。倍率以这辆车第一次调校前的参数为基准，可以恢复。 |
| 自定义形状 | 选择方块、球或圆柱，指定颜色、大小和质量。 |
| 物体检查 | 手持或瞄准松散物品，查看位置和速度、调整质量与缩放。可显示 15 秒碰撞轮廓。先解除固定再调整。 |
| 时间与飞行 | 快速切到清晨、正午、日落、午夜，或按 15 分钟调整。可暂停时间、开始或结束自由飞行。飞行前下车并放下物品，关闭前请靠近地面。 |

车辆选择优先考虑正在乘坐或瞄准的车辆，也可以从约 18 米内的列表选择。车流生成的临时车辆不参与改装。具体项目和油液接口以游戏版本、车型及已安装部件为准。大型物体请在空地生成。

## 与旧版的差异

本版实现上表功能。未包含 Unity 版的主题导入导出、UFO、无敌模式、车牌编辑、玻璃染色、独立变速箱调校、材质替换等功能。未开放会重建道路的项目。

生成、翻新和补液可能随游戏正常存档。临时调校、飞行、缩放和撤销历史不保证跨存档保留。撤销限本次游戏由工具箱生成且未被使用的近期对象，不用于清理原有物品。

## English

Unofficial single-player gameplay port for The Long Drive's Godot new-test branch. Original mod by M-. Ported by Dengjunhe. Install with RoadLoader and enable before launching the game. Back up your saves first.

Alt+M opens a searchable spawner, garage, tuning, shapes, object inspector and time / flight panel. Esc closes it. Some Unity features are unavailable.
