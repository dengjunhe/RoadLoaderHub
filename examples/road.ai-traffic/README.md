# AI Traffic · 公路车流

**原作者：runden** · [TLD Workshop 原作 v69.1](https://tldworkshop.com/mods/ai-traffic?target=unity-stable)

**移植者：Dengjunhe** · RoadLoader 版 v1.0.0

这是面向 Steam《The Long Drive》new-test 分支的非官方单机玩法移植，使用 GDScript 独立实现。原作者署名指向旧版作品。本包不含旧版 DLL、原插件源码、美术资源或游戏文件。

## 安装

关闭游戏，备份存档。在 [RoadLoader Hub](https://dengjunhe.github.io/RoadLoaderHub/#mod/road.ai-traffic) 下载安装包，导入 RoadLoader 后手动勾选本 MOD。下次启动时按 F8 查看加载状态。适配 Godot 4.8，测试使用 Build 27709497。无需其他 MOD。联机和游戏菜单中停用。

## 单机使用

靠近主公路后会自动生成车辆。出生点住宅距离主路较远，先沿支路走向主路，或按 **Alt+J** 在支路试用。新版游戏已使用 F11，移植版使用独立快捷键。

| 快捷键 | 功能 |
| --- | --- |
| Alt+J | 在附近空闲路段生成一辆车。住宅支路限一辆。 |
| Alt+Shift+J | 循环切换关闭、稀疏、正常、繁忙。关闭自动车流后仍可手动生成。 |
| Ctrl+Alt+J | 清除当前临时车流。自动生成会在稍后恢复，持续关闭请调节密度。 |

正常密度最多 4 辆自动车，稀疏 2 辆，繁忙 6 辆。手动生成上限共 8 辆。配置保存在游戏用户目录的 `roadloader_ai_traffic.cfg`。不修改原游戏设置。

## 运行范围

使用新版游戏现有车辆和道路，自动沿道路曲线行驶，探测前方车辆和障碍物，支持出生点支路驶入主路。弯道、坡度、突然闯入的物体都可能造成碰撞，不能保证完全避障。车辆过远、长时间受阻、离开物理模拟范围时会回收。

交通车辆不写入存档。玩家乘坐后会停止自动控制，清理不会移除正在乘坐的车辆。请勿在临时车辆内存放重要物品。密度通过快捷键设置，未复刻旧版配置菜单。

## English

Unofficial single-player gameplay port for The Long Drive's Godot new-test branch. Original mod by runden. Ported by Dengjunhe. Install with RoadLoader and enable before launching the game. Back up your saves first.

Traffic appears near the main road. Alt+J adds one car. Alt+Shift+J changes density. Ctrl+Alt+J clears traffic. Traffic cars are temporary.
