# RoadLoader 插件开发入门

本教程用两个文本文件做一个 MOD，进入《The Long Drive》单机世界后，按 **Alt+H** 显示一句问候。第二步给问候添加当前坐标。已经会写 GDScript 的作者可以直接查 [API v1 参考](https://dengjunhe.github.io/RoadLoaderHub/develop/#api)。

## 先跑一个例子

准备 Windows x64、Steam 的 **new-test** 分支和 [RoadLoader 1.5.0](https://github.com/dengjunhe/RoadLoaderHub/releases/tag/v1.5.0)。关闭游戏并备份存档。将加载器完整解压到 `TheLongDrive.exe` 旁边，运行 `RoadLoader.exe` 并启用加载器。

1. 点击「开发插件」或打开 [在线插件编辑器](https://dengjunhe.github.io/RoadLoaderHub/develop/)。选「旅途问候」，把 ID 改成自己的英文前缀加插件名，填写作者和名称。
2. 在 `main.gd` 中找到 `func greet()`，把「旅途愉快！」替换为你想说的话。保留引号、`%d` 和末尾的 `% count`，它们负责插入问候次数。
3. 点击「下载插件 ZIP」，将这个 ZIP 拖进管理器，手动勾选插件。重启游戏，按 F8 检查加载记录，再按 F8 关闭面板。进单机世界，关闭菜单后按 Alt+H。每按一次，数字应加一。退出再进，计数会延续。

编辑器只在本地生成文件。改动后请及时下载，刷新页面会清空草稿。第一次开发不需要编译加载器，也不需要安装 Godot 编辑器。离线使用可打开 `RoadLoader/SDK/index.html`。

## 从两个文件开始

想自己写一遍时，先关闭游戏并取消勾选上面的示例，避免两个插件同时抢用 Alt+H。用文本编辑器创建下面两个 UTF-8 文件。Windows 资源管理器要显示扩展名，以免把脚本保存成 `main.gd.txt`。

```text
Mods/
└── yourname.hello/
    ├── mod.json
    └── main.gd
```

### 1. 用 mod.json 介绍插件

```json
{
  "id": "yourname.hello",
  "name": "我的第一次出发",
  "author": "YourName",
  "version": "1.0.0",
  "apiVersion": 1,
  "requires": []
}
```

文件夹名与 `id` 相同。`version` 是你自己发布的版本，`apiVersion` 是加载器提供的接口版本。`requires` 列出必须已启用的其他 MOD 的 ID，这里是空数组。

### 2. 在 main.gd 里注册快捷键

```gdscript
extends Node

var api

func _ready() -> void:
    if not has_meta("road_api"):
        get_parent().note("Requires RoadLoader 1.3.0+")
        return
    api = get_meta("road_api")
    if api.bind_key(KEY_MASK_ALT | KEY_H, greet):
        api.log("已就绪，按 Alt+H")

func greet() -> void:
    api.notify("旅途愉快！")
```

点管理器的「刷新」，勾选「我的第一次出发」，重新启动并进入单机世界。按 Alt+H，顶部应短暂显示「旅途愉快！」。

- `extends Node` 让脚本可以挂到游戏的场景树。入口可以继承 Node 的子类，但必须能无参数创建。
- `_ready()` 执行时已能读取加载器放在入口节点上的 `road_api`。此时玩家可能还在菜单。不要在 `_init()` 中读取接口。
- `bind_key` 接收无参数函数 `greet`。写成 `greet()` 会立即执行。注册失败时查日志，重复快捷键、F8 和 Esc 都会被拒绝。
- `notify` 会显示短提示并记日志。`log` 只记日志。F8 面板打开时会隐藏提示。

### 3. 给问候加上玩家坐标

关闭游戏，点插件右侧的文件夹按钮。保留前面的代码，**只替换** `greet()` 函数。保存后重新启动即可，不必重复导入 ZIP。

```gdscript
func greet() -> void:
    var player = api.get_player()
    if not (player is Node3D):
        return
    var p: Vector3 = player.global_position
    api.notify("旅途愉快！当前位置 X %.1f / Z %.1f" % [p.x, p.z])
```

进入单机世界后按一次 Alt+H，走几步再按一次。显示的是当前场景的 X、Z 坐标，游戏移动场景原点后数值可能变化。每次按键都重新取玩家，读档后不会沿用上次的节点。

## 接下来学什么

| 目标 | 参考代码 | 实机验证 |
| --- | --- | --- |
| 保存设置或计数 | [旅途问候](examples/demo.hello/main.gd) 使用 `read_config` 和 `save_config` | Alt+H 两次，重启后再试。配置按 ID 共享，文件最大 64 KiB。 |
| 显示自己的界面 | [坐标面板](examples/demo.position/main.gd) 连接 `world_entered` 和 `world_exited` | Alt+P 显示或隐藏，读档后查看坐标是否继续更新。 |
| 和别的插件联动 | [帧率联动清单](examples/demo.fpslink/mod.json) 和 [脚本](examples/demo.fpslink/main.gd) | 勾选内置的 `road.fps` 和帧率联动。Alt+L 控制帧率显示。 |

启动时加载器先处理依赖，再为每个已挂载的入口发送一次 `mods_ready`。依赖缺失或形成环时会跳过相关插件。可选联动不写进 `requires`，在 `mods_ready` 回调中用 `get_mod(id)` 查找，处理返回 `null` 的情况。进入或离开单机世界、重新加载角色时，用世界信号更新界面并清理旧引用。

## 发现问题时

| 现象 | 先检查 |
| --- | --- |
| 管理器找不到插件 | 文件扩展名、目录层级、ID 与文件夹名，点「刷新」后看「需处理」。 |
| F8 没有记录 | 加载器是否启用、是否勾选、依赖是否齐全、修改后是否重启。查看 `RoadLoader/latest.log`。 |
| 入口挂载了却没反应 | 关闭菜单和文本输入框，确认在单人世界，查看快捷键冲突。脚本错误可到 `%APPDATA%\TLD\logs\godot.log` 按文件名和行号查找。 |
| 同名 ZIP 无法再导入 | 开发时直接修改已安装目录。替换整个插件前先停用、备份并移走旧目录。 |
| 旧版加载器缺少接口 | 升级到 1.3.0 或更新版本。保留 `has_meta` 检查，旧版加载器无法识别 `apiVersion`。 |

早期插件仍可使用 `mod_id`、`mod_dir`、`get_parent().note()` 和 `get_parent().mods`。迁移时可逐项改为 `api.mod_id`、`api.mod_dir`、`api.log()` 和 `api.get_mod(id)`。

## 分享作品

新投稿和版本更新必须采用 [MITNC-1.0（No Claude）](LICENSE)。SDK 1.5.0 按作者署名和当前年份自动附带 LICENSE，可展开协议预览核对。手动打包时，可在[投稿页](https://dengjunhe.github.io/RoadLoaderHub/#upload)填写实际版权人，生成 LICENSE，放在 mod.json 同级再打包。使用 SDK 或在线编辑器导出后，请检查 ZIP 是否包含该文件。仅在本地调试无需此步骤。

投稿 ZIP 最大 100 MB（100 MiB），展开后最大 256 MiB，最多 512 项。25 MB 以内可直接附在 GitHub 投稿单，超过 25 MB 时请在投稿页填写 GitHub Release 的公开 ZIP 下载链接。下载大文件请使用 RoadLoader 1.3.1 或更新版本。

只打包自己的插件文件。把 `mod.json`、`main.gd` 和用到的资源放在 ZIP 根目录，在新目录里检查一次实际解压结果。填写自己的唯一 ID、署名、版本、快捷键和依赖，按 [投稿指南](CONTRIBUTING.md) 到 [上传页](https://dengjunhe.github.io/RoadLoaderHub/#upload) 预检并提交。移植作品用 `author` 保留原作者，用 `portedBy` 标注移植者。

脚本与游戏拥有相同的账户权限，只启用可信的插件。示例在 Steam new-test 的 Build 27709497、Godot 4.8 单机环境验证。游戏更新可能改变场景和玩家字段，发布前请在目标版本复测。

[完整 API 参考](https://dengjunhe.github.io/RoadLoaderHub/develop/#api) · [接口实现](loader/RoadLoader/loader.gd) · [Godot 第一个脚本](https://docs.godotengine.org/zh-cn/stable/getting_started/step_by_step/scripting_first_script.html) · [Godot 信号](https://docs.godotengine.org/zh-cn/stable/getting_started/step_by_step/signals.html)
