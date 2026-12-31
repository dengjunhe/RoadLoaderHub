RoadLoader 1.5.0  |  The Long Drive  |  Windows x64
作者 / Author    Dengjunhe
B 站 / Bilibili    https://space.bilibili.com/323900695?spm_id_from=333.1007.0.0
中文说明 · English below

在线仓库 https://dengjunhe.github.io/RoadLoaderHub/
主窗口常驻「我的 MOD」和「在线仓库」两个页签。Ctrl + 1 / Ctrl + 2 切换，Ctrl + F 搜索，
F5 刷新，Esc 返回上层。也可用 RoadLoader.exe --hub 直接打开仓库。启动本地页时不联网。
按名称、ID、作者、移植者或快捷键查找，按分类、安装状态和收藏筛选。点卡片标题或截图
看详情，点实机图放大。卡片上的提示和按键不会遮住详情原图。星标收藏保存在本机。
点「下载安装」，完成后点「去勾选」，或打开详情确认启用。请先核对作者、依赖和版本。
网络异常时可浏览上次成功同步的目录和已查看的图片，刷新成功后再安装。缓存和收藏位于
RoadLoader/Hub 内，其中 favorites.txt 为收藏列表。可关闭启动器后删除 screenshots 缓存。
下载经过 SHA-256 和包内清单校验，新安装的 MOD 默认关闭。校验只能确认文件与目录一致，
不能证明脚本安全。同名目录不会覆盖。升级 MOD 前先停用、备份并移走旧目录。
SDK 会按作者署名和当前年份自动生成 MITNC-1.0（No Claude）LICENSE。请核对版权人。
原创投稿缺少 LICENSE 时，确认授权后可另存一份新 ZIP，请提交新文件。移植需先核实授权。
「投稿 MOD」可在启动器内预检 ZIP、选择分类、填写简介，自动读取包内 ID、作者和版本。
核对后点「去 GitHub 确认」，在浏览器登录并提交。启动器不会自动上传文件，也不会保存
GitHub 密码。可在投稿后的评论里附上有权公开的实机截图。ZIP 最大 100 MB（100 MiB）。
25 MB 以内可附在 GitHub 投稿单中。超过 25 MB 时，上传到自己的公开 GitHub Release，
把 ZIP 下载直链粘贴到投稿页，生成含链接和校验值的投稿单。
投稿附件公开可见，上架前由维护者人工审核。联网失败仍可在管理器导入本地 ZIP。

单机玩法移植（从在线仓库单独下载，默认关闭）
• M-ultiTool，原作者 M-，移植者：Dengjunhe。Alt+M 打开工具箱，Esc 关闭。
• AI Traffic，原作者 runden，移植者：Dengjunhe。Alt+J 生成，Alt+Shift+J 调密度，Ctrl+Alt+J 清理。
• Attach EVERYTHING，原作者 Kuri，移植者：Dengjunhe。Alt+K 固定或解除，Alt+Shift+K 撤销。
这些是适配 new-test 的非官方玩法移植，功能与原版有差异。完整说明见各 MOD 目录的 README.md。

从 1.0 至 1.3.1 升级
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
   压缩包最多 100 MiB，解压后最多 256 MiB。本地导入最多 4096 项，投稿最多 512 项。
   投稿时可以保留 .b3d 等模型和其他资源的原扩展名，文件不必改名。
   在线仓库中的大包从 RoadLoaderHub 的 GitHub Release 下载。新导入的 MOD 默认停用。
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

给作者 · RoadLoader API v1

点击管理器里的「开发插件」打开随包附带的中文教程和 ZIP 生成器。
离线入口为 RoadLoader/SDK/index.html。在线地址 https://dengjunhe.github.io/RoadLoaderHub/develop/
可选择旅途问候（Alt+H）、坐标面板（Alt+P）或帧率联动（Alt+L，需同时启用 road.fps）。
生成器只在浏览器中处理代码，不执行脚本。解压后可以用文本编辑器继续修改。
直接改已安装的 Mods/<id>/main.gd 后重启游戏即可，不必反复导入同名 ZIP。

最小示例。请将 mod.json 和 main.gd 放入同一个名为 yourname.hello 的目录。
mod.json
    {"id":"yourname.hello","name":"旅途问候","author":"YourName","version":"1.0.0","apiVersion":1,"requires":[]}

main.gd
    extends Node

    func _ready() -> void:
        if not has_meta("road_api"):
            get_parent().note("Requires RoadLoader 1.3.0+")
            return
        var api = get_meta("road_api")
        api.log("Hello from " + api.mod_id)
        api.bind_key(KEY_MASK_ALT | KEY_H, greet)

    func greet() -> void:
        get_meta("road_api").notify("旅途愉快！")

入口继承 Node 或子类，支持无参数构造。_ready() 时可能还在菜单。
通过 api.world_entered 和 api.world_exited 管理场景变化，取玩家时检查 api.get_player() 是否为空。
api.read_config() 与 api.save_config() 按插件 ID 保存 JSON 配置，单份不超过 64 KiB。
可选联动在 api.mods_ready 之后通过 api.get_mod(id) 查找，必需依赖写入 requires 数组。
未声明 apiVersion 的旧插件按已有规则加载。原有 mod_id、mod_dir、get_parent().note() 和 mods 字典保留。
旧版加载器不识别 apiVersion，向其他人发布前请保留 has_meta 检查并注明最低版本 1.3.0。
每个 ID 用小写字母或数字开头，最多 64 位，段间用单点分隔，也可包含短横线和下划线。
社区保留 road. 前缀。每次更新请递增三段版本号，保留原账号和 ID。
移植作品保留原作者 author，另填 portedBy。可附 originalVersion 和 sourceUrl。
只打包自己的插件文件，不要包含游戏本体、个人配置、密钥或无权分发的内容。

English

My mods and Mod Hub share a single window. Ctrl+1 and Ctrl+2 switch tabs.
Use RoadLoader.exe --hub for direct access. My mods starts without network traffic.
Search, filter by category or installation state, star favorites and enlarge screenshots.
Click Install, then Manage. Mods remain disabled until you confirm that you trust them.
Hash and manifest checks verify consistency only. Back up customized mods before
moving existing folders for an update. Files are never silently overwritten.
A cached catalog can be browsed offline. Refresh successfully before installing.
Favorites and cached pictures are stored under RoadLoader/Hub on this machine.
Submit checks a local ZIP and prepares a draft. Sign in and submit on GitHub in the
browser. For files up to 25 MB attach the same ZIP to the public issue. For larger
files use a public Release link. Add an in-game screenshot in a comment if desired.
Submissions are public and reviewed by the maintainer.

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
a single folder. Up to 100 MiB per ZIP and 256 MiB unpacked. Local imports allow 4096
entries, community submissions 512. Existing folders are never overwritten.
Keep original asset names, including .b3d models and extensionless resources.
For manual installs use Mods/<id>/ and Refresh. Uncheck before removing or replacing.
Install and check required IDs separately. Missing or cyclic dependencies are skipped.

Disable loader before moving the game, changing branch or uninstalling. This removes
only the generated override.cfg. If necessary, back up and move the generated file
whose first line is "; RoadLoader 1.0" out of the game folder. Preserve other configs.
Remove RoadLoader.exe and RoadLoader/ after disabling. Back up your Mods/ first.
Check RoadLoader/latest.log and %APPDATA%\TLD\logs\godot.log for errors.
A loaded node can still fail at runtime. A faulty mod can crash the game.

Use Build mods to open RoadLoader/SDK/index.html. The offline Chinese guide
generates ZIP templates for Alt+H greetings, an Alt+P position HUD and an
Alt+L integration with road.fps. Edit the extracted main.gd and restart to test.
API v1 requires RoadLoader 1.3.0 or later. Set "apiVersion": 1 in mod.json.
Check has_meta("road_api") in _ready(), then use get_meta("road_api").
Use world_entered and world_exited to refresh references across scene changes.
API shortcuts run in single player only. Config is per MOD ID, up to 64 KiB.
The old mod_id, mod_dir, get_parent().note() and mods map remain available.
See https://dengjunhe.github.io/RoadLoaderHub/develop/#api for the reference.
Rebuild the manager on Windows using RoadLoader/src/build.ps1.
