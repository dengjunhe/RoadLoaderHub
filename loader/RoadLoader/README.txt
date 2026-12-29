RoadLoader 1.2.2  |  The Long Drive  |  Windows x64
作者 / Author    Dengjunhe
B 站 / Bilibili    https://space.bilibili.com/323900695?spm_id_from=333.1007.0.0
中文说明 · English below

在线仓库 https://dengjunhe.github.io/RoadLoaderHub/
点击「在线仓库」可搜索并下载安装。管理器仅在你打开仓库或点击下载时请求目录和文件。
下载经过 SHA-256 和包内清单校验，新安装的 MOD 默认关闭。校验只能确认文件与目录一致，
不能证明脚本安全。同名目录不会覆盖。升级 MOD 前先停用、备份并移走旧目录。
「上传 MOD」会打开网页。选择 ZIP 预检，用 GitHub 账号将同一文件附到投稿单后提交。
投稿附件公开可见，上架前由维护者人工审核。联网失败仍可在管理器导入本地 ZIP。

单机玩法移植（从在线仓库单独下载，默认关闭）
• M-ultiTool，原作者 M-，移植者：Dengjunhe。Alt+M 打开工具箱，Esc 关闭。
• AI Traffic，原作者 runden，移植者：Dengjunhe。Alt+J 生成，Alt+Shift+J 调密度，Ctrl+Alt+J 清理。
• Attach EVERYTHING，原作者 Kuri，移植者：Dengjunhe。Alt+K 固定或解除，Alt+Shift+K 撤销。
这些是适配 new-test 的非官方玩法移植，功能与原版有差异。完整说明见各 MOD 目录的 README.md。

从 1.0 至 1.2.1 升级
关闭管理器和游戏，备份改动过的示例 MOD，然后将新版解压到原目录，覆盖同名文件。
保留现有的 override.cfg 和 RoadLoader/enabled.txt，不需要重新勾选。
原先由管理器写入的配置首行仍保留「; RoadLoader 1.0」作为兼容标记。

常用操作
• 在标题下方点击「作者 Dengjunhe · B 站主页」可用默认浏览器访问作者空间。
• Ctrl + F 搜索名称、ID、作者或移植者。F5 重新扫描。Esc 清除搜索并返回全部列表。
• 切换「已勾选」或「需处理」筛选，悬停在问题描述上可看到完整原因。
• 每行右侧的文件夹按钮打开对应 MOD 目录。可同时拖入多个 ZIP，各包独立导入。
• 需处理列表检查目录、清单和依赖。脚本运行结果请看游戏内 F8 面板和日志。

适用于 Steam 的 new-test 分支。已测试 Build 27709497，Godot 4.8。
这是非官方工具。旧版 Unity 的 DLL、BepInEx 插件不能直接使用。
只启用可信作者的 MOD。脚本与游戏拥有相同的账户权限，加载器没有沙箱。
建议先备份存档，先在单人模式测试。未验证联机兼容性。

玩家快速上手

1. 关闭游戏。在 Steam 库右击游戏，选择「管理」>「浏览本地文件」。
2. 将整个压缩包解压到这里，确保 RoadLoader.exe 和 TheLongDrive.exe 在同一层。
   保留 RoadLoader 和 Mods 目录。管理器使用 Windows 自带的 .NET Framework 4.8。
3. 双击 RoadLoader.exe，点击「启用加载器」。若已有其他 override.cfg 会停止写入。
4. 勾选 Road FPS，确认信任后点击「Steam 启动游戏」。平时从 Steam 直接启动也生效。
   F7 切换帧率显示，F8 切换加载状态（最近最多 14 条状态信息）。所有勾选在下次启动时生效。
5. 将其他 RoadLoader 格式的 ZIP 拖进窗口，或点击「导入 ZIP」，然后勾选。
   ZIP 根目录或唯一一层子目录下须有 mod.json 和 main.gd。每包一个 MOD，
   最多 4096 项，解压后最多 256 MiB。新导入的 MOD 默认停用。
   手动安装时放在 Mods/<id>/，点击刷新。请先取消勾选再移走或替换旧目录，
   以免同一 ID 的新文件沿用原有勾选。管理器不会覆盖同名 MOD。
6. 缺少依赖时另行安装并勾选对应 ID。循环依赖需要作者修改。管理器不下载依赖。

恢复与排错

• 「全部停用」清空勾选，「停用加载器」移除管理器生成的启动配置，保留 MOD 和选择。
• 若启动失败，关闭游戏后停用加载器。也可手动备份并移走游戏根目录下由本工具
  创建的 override.cfg（首行为 ; RoadLoader 1.0）。不要删除其他程序的配置。
  原有配置或已手工修改的文件不会被管理器覆盖。没有自动合并功能。
• 移动游戏目录、切换分支或彻底卸载前先停用加载器。若已移动，把原生成文件
  备份移走后重新启用，让管理器写入新路径。卸载时移走 RoadLoader.exe、RoadLoader
  目录以及不再需要的 Mods 内容。请先备份自己的 MOD。
• RoadLoader/latest.log 记录最近一次启动，脚本错误详见 %APPDATA%\TLD\logs\godot.log。
  Loaded 表示入口已挂载，无法保证脚本逻辑正常。故障 MOD 可能使游戏崩溃。
  更新游戏后若不能使用，请先停用加载器，再核对版本。
• 若 Steam 库只读，需先让当前用户对游戏目录有写权限。无需管理员权限运行游戏。

给作者

复制 Mods/road.fps 作为模板。目录名必须与 id 完全一致。所有文件保存为 UTF-8。
示例布局
    Mods/example.hello/mod.json
    Mods/example.hello/main.gd

mod.json（标准 JSON，name、version 均为字符串）
    {"id":"example.hello","name":"Hello","version":"1.0.0","requires":[]}

main.gd
    extends Node
    func _ready() -> void:
        get_parent().note("Hello from " + str(get_meta("mod_id")))
        print(get_meta("mod_dir"))

入口须继承 Node 或其子类，支持无参数构造。使用 _ready() 而非 _init() 访问元数据。
get_meta("mod_dir") 是绝对目录，get_meta("mod_id") 为 ID。可通过
get_parent().mods["road.fps"] 访问已声明依赖的节点。加载器挂在 /root/RoadLoader。
加载时间为启动时的延迟调用，游戏场景未必已就绪，必要时监听 get_tree().scene_changed。
ID 最长 64 个字符，以小写字母或数字开头，可使用小写字母、数字、下划线、短横线、
分隔段落的单点。可选的 author 字符串会显示在名称下方，支持按作者搜索。requires 可省略或填 ID 数组，例如 ["road.fps"]。不比较依赖版本。
管理器按 ID 排序保存 RoadLoader/enabled.txt，每行一项。依赖先于使用它的 MOD 挂载。
移植作品保留原作者 author，另填 portedBy。可在 originalVersion 和 sourceUrl 中记录原作版本和 TLD Workshop 链接。
打包时只压缩自己的 MOD 文件，不要分发游戏本体、游戏资源或个人配置。

English

Browse the online Mod Hub to search and install catalog ZIPs. Hash and manifest
checks verify consistency only. Review code before enabling. Submit via the website,
attaching the same ZIP to the public GitHub issue. Releases require manual review.

To upgrade, close the game and manager. Back up customized sample files, then
extract the new package over the previous version. Keep override.cfg and enabled.txt.
Click the Dengjunhe button for Bilibili. Ctrl+F searches titles, IDs and authors.
F5 refreshes the list. Esc clears filters. Drop multiple ZIPs to import in bulk.
The Issues filter shows invalid files and blocked dependencies. Check the log for
runtime errors. For ports, keep the original creator in author and add portedBy.
Available separately from the Hub for single player only
  Alt+M   M-ultiTool by M- (ported by Dengjunhe)
  Alt+J   AI Traffic by runden (ported by Dengjunhe)
  Alt+K   Attach EVERYTHING by Kuri (ported by Dengjunhe)
These are unofficial gameplay ports. See each mod's README.md for differences.

Unofficial Windows x64 loader for The Long Drive, Steam new-test, Godot 4.8.
Tested on build 27709497. Legacy Unity DLLs and BepInEx plugins are incompatible.
Mods run with your account privileges. Only enable trusted code. Back up saves first.
Multiplayer compatibility is untested.

Close the game. Extract everything beside TheLongDrive.exe. Run RoadLoader.exe
(.NET Framework 4.8), click Enable loader, check Road FPS and launch from Steam.
F7 toggles the sample FPS counter. F8 shows recent loader messages.
Drag a ZIP onto the manager or use Import ZIP, then check the new mod.
Changes apply on next launch. ZIPs need mod.json and main.gd at the root or inside
a single folder. Limits are 4096 entries and 256 MiB unpacked. No overwrites.
For manual installs use Mods/<id>/ and Refresh. Uncheck before removing or replacing.
Install and check required IDs separately. Missing or cyclic dependencies are skipped.

Disable loader before moving the game, changing branch or uninstalling. This removes
only the generated override.cfg. If necessary, back up and move the generated file
whose first line is "; RoadLoader 1.0" out of the game folder. Preserve other configs.
Remove RoadLoader.exe and RoadLoader/ after disabling. Back up your Mods/ first.
Check RoadLoader/latest.log and %APPDATA%\TLD\logs\godot.log for errors.
A loaded node can still fail at runtime. A faulty mod can crash the game.

Authors can copy Mods/road.fps. See the JSON and GDScript examples above.
Use UTF-8, a matching lowercase folder and ID, a string version and optional
requires array of IDs. Dependencies load first, without version checks.
Extend Node with a zero-argument constructor. In _ready(), get_meta("mod_dir")
returns the absolute mod directory. get_parent().mods maps loaded IDs to nodes.
Wait for scene_changed if your mod needs the game scene. Ship only your own files.
Rebuild the manager on Windows using RoadLoader/src/build.ps1.
