# Attach EVERYTHING · 万物固定

**原作者：Kuri** · [TLD Workshop 原作 v2.11](https://tldworkshop.com/mods/attach-everything?target=unity-stable)

**移植者：Dengjunhe** · RoadLoader 版 v1.0.0

这是面向 Steam《The Long Drive》new-test 分支的非官方单机玩法移植，使用 GDScript 独立实现。原作者署名指向旧版作品。本包不含旧版 DLL、原插件源码、美术资源或游戏文件。

## 安装

关闭游戏，备份存档。在 [RoadLoader Hub](https://dengjunhe.github.io/RoadLoaderHub/#mod/road.attach-everything) 下载安装包，导入 RoadLoader 后手动勾选本 MOD。下次启动时按 F8 查看加载状态。适配 Godot 4.8，测试使用 Build 27709497。无需其他 MOD。联机和游戏菜单中停用。

## 单机使用

1. 用游戏原有的抓取操作拿起松散物品，按需要旋转到合适角度。
2. 瞄准约 8 米内的车身、墙面、地面或另一件物品，按 **Alt+K** 固定。
3. 空手瞄准已固定物品，按 **Alt+K** 解除。按 **Alt+Shift+K** 解除最近一次固定。

支持多层连接。可以先把足球固定到车上，再把别的物品固定到球上。固定物会跟随目标移动和旋转，期间暂停自身的物理碰撞。解除时恢复原始碰撞设置。单个世界最多记录 256 个固定关系，不能建立循环。

## 存档与兼容

关系随游戏存档保存，读档时按原节点标识和场景重新连接。仅当物品与目标都能由游戏恢复时有效。建筑被替换、物体被销毁、游戏版本变更或其他 MOD 重新生成目标时，可能无法恢复。不支持将车辆当作手持物品固定，也不能将物品固定到角色或 AI Traffic 的临时车辆上。

移除 MOD 前建议先解除重要物品的固定并另存进度。若关闭 MOD 后再保存，游戏不会继续记录这些连接。固定效果采用新版引擎的相对变换，不模拟焊接关节的重量、碰撞和承载。

## English

Unofficial single-player gameplay port for The Long Drive's Godot new-test branch. Original mod by Kuri. Ported by Dengjunhe. Install with RoadLoader and enable before launching the game. Back up your saves first.

Hold an item and aim at a surface, then press Alt+K. With empty hands, aim at a fixed object and press Alt+K to detach it. Alt+Shift+K undoes the last link. Save restoration requires both objects to exist.
