# RoadLoader 1.3.0 · 插件 API v1 与中文开发套件

[打开插件编辑器](https://dengjunhe.github.io/RoadLoaderHub/develop/) · [查阅 API](https://dengjunhe.github.io/RoadLoaderHub/develop/#api) · [从零编写插件](https://github.com/dengjunhe/RoadLoaderHub/blob/main/DEVELOPING.md) · [上传 MOD](https://dengjunhe.github.io/RoadLoaderHub/#upload)

## 第一次写插件

1. 在管理器点「开发插件」，选「旅途问候」，填写 ID 和作者，修改 `greet()` 中的问候语。
2. 点「下载插件 ZIP」，把生成的文件拖进管理器。检查来源并手动勾选后，从 Steam 启动游戏。
3. 进入单机世界，关闭菜单，按 **Alt+H** 看提示。再按一次，问候次数会增加。按 **F8** 可查看最近的加载记录。

也可以直接导入 [旅途问候](https://dengjunhe.github.io/RoadLoaderHub/develop/samples/demo.hello.zip)、[坐标面板](https://dengjunhe.github.io/RoadLoaderHub/develop/samples/demo.position.zip)（Alt+P）或 [帧率联动](https://dengjunhe.github.io/RoadLoaderHub/develop/samples/demo.fpslink.zip)（Alt+L，需同时勾选 `road.fps`）。

## 新接口

- 在入口的 `_ready()` 中通过 `get_meta("road_api")` 获取专属接口。支持加载完成、进入和离开世界的信号，单机玩家查询、组合键、日志、屏幕提示、按插件 ID 保存的 JSON 配置以及插件间联动。
- 新插件在 `mod.json` 中声明 `"apiVersion": 1`。未声明该字段的旧插件仍可使用。投稿预检、目录和安装流程会核对接口版本。
- 单机实测覆盖三个模板、自定义中文 ZIP、保存后读档及 [上个版本的三款玩法移植](https://github.com/dengjunhe/RoadLoaderHub/releases/tag/v1.2.2)。新模板单独提供，不会自动启用。

## 下载与升级

**玩家和开发者** 下载 `RoadLoader-1.3.0-win64.zip`，其中已包含离线教程、编辑器和模板。适用于 Windows x64、Steam **new-test** 分支。本次测试版本为 Build 27709497，Godot 4.8。

关闭游戏和管理器，备份存档和改过的示例，将安装包完整解压到 `TheLongDrive.exe` 所在目录。升级保留 `override.cfg`、`RoadLoader/enabled.txt` 和已有 MOD。首次使用请运行 `RoadLoader.exe` 并点击「启用加载器」。

**仅需教程** 可单独下载 `RoadLoader-SDK-v1.zip`，完整解压后打开 `index.html`。请导入编辑器生成的 ZIP 或 `samples` 内的单个插件，整个开发套件不能作为 MOD 导入。

本项目为非官方工具，安装包未签名。脚本和游戏使用相同账户权限，请仅启用可信代码。未验证联机兼容性，旧版 Unity DLL 不适用。

## 文件校验

| 文件 | SHA-256 |
| --- | --- |
| RoadLoader-1.3.0-win64.zip | `bead192d83d4894e31c91533f744aadfdc0c7f9d19b388f1f29f7baa8c340a8e` |
| RoadLoader-SDK-v1.zip | `110d8ce0393dde115984064f31192f2a8f2df5a370023ec51234035ff6d1ca4c` |

加载器作者 [Dengjunhe · B 站主页](https://space.bilibili.com/323900695?spm_id_from=333.1007.0.0)
