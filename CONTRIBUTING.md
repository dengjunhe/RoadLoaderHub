# 投稿指南

打包前先确认你有权公开分享全部内容。投稿会公开 GitHub 账号、表单和附件。请勿放入游戏本体、存档、密码、令牌、个人路径或未经授权的素材。

第一次写插件可以使用 [在线编辑器](https://dengjunhe.github.io/RoadLoaderHub/develop/) 或阅读 [插件开发指南](DEVELOPING.md)。投稿前请换成自己的 ID 和作者署名，完成单机测试，并在简介中注明支持的加载器版本。请提交单个插件的 ZIP，开发套件本身不能导入。

## 投稿作品的许可

新投稿和版本更新必须采用 [MITNC-1.0（No Claude）](LICENSE)。SDK 1.5.0 会自动附带 LICENSE。启动器 1.5.0 检测到原创 ZIP 缺少许可时，会请你确认授权并另存新包，投稿请使用新包。也可以在[投稿页](https://dengjunhe.github.io/RoadLoaderHub/#upload)填写实际版权人，生成 LICENSE，放在 mod.json 同级再打包。

- 核对年份和署名，勿照搬仓库的版权行。只放一份 LICENSE 或 LICENSE.txt，使用 UTF-8，保留完整正文。仅写协议名或链接无法通过审核。
- 移植或改编时请保留原作者、来源和原许可，另列移植者。原许可可放入 licenses/ 子目录。请在投稿单说明授权依据，无法按 MITNC-1.0 发布时请勿投稿。
- 启动器和 GitHub 直接投稿也须遵守以上规则。旧启动器可能不会提示缺失协议，审核端会再次核对 ZIP。历史版本保留原许可。

## 从启动器投稿

使用 RoadLoader 1.5.0 或更新版本时，打开「在线仓库」，点击「投稿 MOD」，拖入单个 ZIP，填写简介和分类，核对预检读取的 ID、版本及署名。点击「去 GitHub 确认」，在浏览器中按页面提示附上同一个 ZIP 或核对公开 Release 直链，最后由你提交。预检本身不会上传文件。

可以在投稿后的评论里附 16∶9 实机截图和常用快捷键，确认画面有权公开且不含个人信息。封面由审核者选用本版本的真实游戏画面，提示和快捷键由网页与启动器显示。没有合适截图时只展示名称和分类。

## 一次提交一个 ZIP

1. [打开上传页](https://dengjunhe.github.io/RoadLoaderHub/#upload)，拖入你的 MOD ZIP。浏览器会在本地读取清单、检查基本结构并计算 SHA-256。
2. 填写分类、功能和快捷键，确认有权公开分发。网页会根据 ZIP 大小提示提交方式。
   - **不超过 25 MB**。点「前往 GitHub 附件投稿」，把同一个 ZIP 拖入新 Issue 正文，等上传完成后再提交。[GitHub 附件大小说明](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/attaching-files)
   - **超过 25 MB，最大 100 MB**。在自己的公开仓库[创建 GitHub Release](https://docs.github.com/zh/repositories/releasing-projects-on-github/managing-releases-in-a-repository)，把同一个 ZIP 上传为附件，发布后复制 Assets 下该 ZIP 的下载链接。粘贴到投稿页，点「前往 GitHub 链接投稿」。链接和校验值会写入 Issue。只需核对并提交一次，无需重复传附件。
3. 每份投稿只提供一个 ZIP。保留自动填写的标题、字段、SHA-256 和授权声明。若登录后正文丢失，回到上传页复制下方备份，重新打开投稿单并核对附件或链接。
4. [在 Issues 中跟进](https://github.com/dengjunhe/RoadLoaderHub/issues)。维护者会人工阅读脚本并核对投稿。通过后作品自动上架，官网发布需要一些时间。加载器中重新打开「在线仓库」即可刷新。若被退回，修正后请重新生成投稿单，避免复用旧文件的校验值。

更新时请使用原投稿 GitHub 账号、相同 MOD ID 和更高的三段版本号。需要下架时，用同一账号提交 Issue，注明 MOD ID 和原投稿编号。下架目录条目不会移除 Git 历史或已被下载的副本。

## 大文件下载链接

直接下载地址示例为 `https://github.com/yourname/yourrepo/releases/download/v1.0.0/yourname.hello.zip`。使用公开的 HTTPS 地址和单段版本标签。请勿粘贴 Release 介绍页、网盘、带查询参数的临时跳转地址、自动生成的源码包或含凭据的链接。审核完成前请勿更换文件。后台会重新计算 SHA-256，并核对清单、原作者和移植者。上架后玩家从 RoadLoaderHub 下载审核过的版本。

## 压缩包结构

普通 ZIP 最高 100 MB（100 MiB，共 104,857,600 字节），最多 512 项，解压后不超过 256 MiB。使用 Deflate 或不压缩，不接受加密、分卷、符号链接或隐藏文件。根目录或唯一一层子目录要有以下两个 UTF-8 文件。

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
- ZIP 内资源不限扩展名。模型、贴图、配置数据和无后缀资源按原文件名打包，例如 `assets/model/173_2.b3d`。文件名和文本请使用 UTF-8。压缩包通过预检后仍需人工审核。不要附带可执行程序、安装器或外部下载器。

查看 [示例源码](examples/)。可以先在自己的游戏副本里离线测试。管理器本地导入规则与社区分享规则不同，能本地导入不代表一定能通过投稿检查。
