# 投稿指南

打包前先确认你有权公开分享全部内容。投稿会公开 GitHub 账号、表单和附件。请勿放入游戏本体、存档、密码、令牌、个人路径或未经授权的素材。

第一次写插件可以使用 [在线编辑器](https://dengjunhe.github.io/RoadLoaderHub/develop/) 或阅读 [插件开发指南](DEVELOPING.md)。投稿前请换成自己的 ID 和作者署名，完成单机测试，并在简介中注明支持的加载器版本。请提交单个插件的 ZIP，开发套件本身不能导入。

## 一次提交一个 ZIP

1. [打开上传页](https://dengjunhe.github.io/RoadLoaderHub/#upload)，拖入你的 MOD ZIP。浏览器会在本地读取清单、检查基本结构并计算 SHA-256。
2. 填写分类和功能说明，写明快捷键，确认分发权限。点击「前往 GitHub 附件投稿」。
3. 登录 GitHub。在新 Issue 的正文中拖入同一个 ZIP，等上传进度结束、附件链接出现后再点击 Create。每份投稿只附一个 ZIP。保留自动填写的标题、字段、SHA-256 和授权声明。若登录后正文丢失，回到上传页复制下方备份，重新打开投稿单并补上附件。
4. [在 Issues 中跟进](https://github.com/dengjunhe/RoadLoaderHub/issues)。维护者会人工阅读脚本并核对投稿。通过后作品自动上架，官网发布需要一些时间。加载器中重新打开「在线仓库」即可刷新。若被退回，修正后请重新生成投稿单，避免复用旧文件的校验值。

更新时请使用原投稿 GitHub 账号、相同 MOD ID 和更高的三段版本号。需要下架时，用同一账号提交 Issue，注明 MOD ID 和原投稿编号。下架目录条目不会移除 Git 历史或已被下载的副本。

## 压缩包结构

普通 ZIP，最多 8 MiB、512 项、解压后 32 MiB。使用 Deflate 或不压缩，不接受加密、分卷、符号链接或隐藏文件。根目录或唯一一层子目录要有以下两个 UTF-8 文件。

`mod.json` 的示例内容

```json
{"id":"yourname.hello","name":"旅途问候","version":"1.0.0","author":"YourName","apiVersion":1,"requires":[]}
```

移植作品请在 `author` 保留原作者，在 `portedBy` 单独填移植者。可选填原作版本 `originalVersion` 和 TLD Workshop 原作链接 `sourceUrl`。仓库和管理器会分别显示署名，投稿账号只用于审核与后续维护。更新移植包时保留原作者、移植者和原作链接。署名不能替代分发授权。

`main.gd` 的示例内容

```gdscript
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
```

- 使用 API v1 时声明 `"apiVersion": 1`，请使用数字。旧插件可省略该字段。需要 RoadLoader 1.3.0 或更高版本才能运行上面的示例。
- ID 长度 1–64，用小写英文字母或数字开头。可用小写字母、数字、短横线、下划线及分段的点，不能用 Windows 保留名称。项目保留 `road.` 前缀。
- 版本号形如 `1.0.0`，每段最多 6 位，不含前导零。清单不超过 64 KiB。名称最多 60 字符，作者最多 48 字符。
- 入口继承 Node 或其子类，支持无参数构造。目录可通过 `get_meta("mod_dir")` 访问。可选的 `requires` 是依赖 ID 数组，最多 32 个，需要对应作品先上架，不能形成环。
- 支持 gd、json、md、txt、png、jpg、jpeg、webp、ogg、wav、csv、tres、tscn、gdshader、svg。请使用 UTF-8 文件名，不要放 DLL、安装程序、嵌套 ZIP、外部下载器或其他可执行程序。

查看 [示例源码](examples/)。可以先在自己的游戏副本里离线测试。管理器本地导入规则与社区分享规则不同，能本地导入不代表一定能通过投稿检查。
