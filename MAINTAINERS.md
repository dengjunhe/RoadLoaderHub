# RoadLoader Hub 维护手册

网站由 GitHub Pages 从 main 分支的 /docs 目录发布。新版加载器和网页读取 catalog-v2.json，早期加载器读取过滤后的 catalog.json。GitHub Issues 收件，仓库维护者人工审核。没有服务器密钥，也无需让投稿者拥有仓库写入权限。

## 审核一个投稿

新投稿和版本更新必须采用 [MITNC-1.0（No Claude）](LICENSE)。在[投稿页](https://dengjunhe.github.io/RoadLoaderHub/#upload)填写实际版权人，生成 LICENSE，放在 mod.json 同级再打包。审核时核对版权人、授权范围和移植来源，文本检查无法验证授权真伪。授权不明确时请退回补充。历史版本保留原许可。

需要 Python 3.10+、Git 和已登录正确账号的 GitHub CLI。以下命令从仓库根目录运行。请将编号、文件路径和描述换成真实内容。

1. 确认 Issue 作者、许可和附件来源，下载 ZIP 至仓库之外或 .review 目录。未审核文件不要放进游戏目录。运行以下命令获取清单、条目和 SHA-256。

```powershell
python tools/hub.py inspect .review/example.zip
```

2. 把输出的 SHA-256 与 Issue 正文比对。人工阅读归档中的全部脚本、场景、资源及依赖。核实分发授权和说明，留意额外下载、外部程序、非必要网络访问或读写个人文件的行为。检查不充分时不要上架或运行。脚本从不执行被审核的代码。
3. 完成审核后，在 main 的最新副本中执行以下命令。SHA-256 使用核对过的原附件值。命令通过 gh api 读取未关闭 Issue 的 GitHub 数字账号 ID，检查投稿哈希、附件格式、ID 归属、依赖和版本号，生成本地更新。它不会自动推送，也不会关闭 Issue。

```powershell
git pull --ff-only
python tools/hub.py approve 12 .review/example.zip --sha256 "替换为64位校验值" --title "作品标题" --summary "作品说明和快捷键" --category "实用工具"
python tools/hub.py check
git status --short
git diff -- docs/catalog-v2.json docs/catalog.json
```

允许的分类为「界面显示」「实用工具」「辅助功能」「车辆」「地图」「其他」。封面只选用当前版本的实机截图。无图时保留名称与分类。原附件指纹为 sourceSha256。维护工具移除 ZIP 附加元数据、统一根目录并重新打包，因此玩家校验的是 sha256。

4. 可在审核面板选择实机截图，也可以在本地已更新的目录中用下面的命令添加。只采用亲自测试或有分发许可的实机画面，避开账号、聊天、房间号和存档列表。建议 16∶9，JPEG 最大 1920 × 1080，512 KiB。先清除元数据。功能提示和按键会叠加在卡片上，原图不烧录文字。新版本要重新核对截图。

```powershell
python tools/screenshot.py yourname.hello 1.0.0 .review/game.jpg --caption "打开面板" --hotkey "Alt+H"
python tools/hub.py check
```

同时提交命令输出对应的 `docs/screenshots/<校验值>.jpg` 和两份目录。旧字段 `cover` 只用于旧版兼容。实机图单独保存，不影响 ZIP 指纹。

5. 先核对发布位置。普通包在 `docs/files`，大包在 `.review/packages`。小包按下方示例提交。大包请先完成下节的 Release 上传与校验，只提交两份目录。两个目录必须在同一提交中更新。

```powershell
git add -- docs/catalog-v2.json docs/catalog.json docs/files/yourname.hello-1.0.0.zip
git diff --cached --stat
git commit -m "Publish yourname.hello 1.0.0"
git push origin main
```

等待 Pages 构建完成，打开 https://dengjunhe.github.io/RoadLoaderHub/ 核对下载。之后可手动关闭该 Issue。上传者仍可编辑 Issue，不要把描述直接当作终端命令。

## 大文件维护

投稿可以来自 GitHub Issue 附件或公开 Release 的单个 ZIP。最大 100 MiB，解压后最多 256 MiB，最多 512 项。对所有来源都按投稿单 SHA-256 核对，勿执行待审脚本。

重打包后不超过 8 MiB 的 ZIP 随网页分发。超过 8 MiB 的 ZIP 保存在本仓库的 GitHub Releases，目录中的 `releaseTag` 由投稿编号决定，每 100 个编号一组。玩家从固定仓库下载并校验，作者提供的外部链接仅用于审核。`catalog.json` 排除大包及依赖它们的作品，防止旧版加载器因文件大小拒绝整个目录。

使用审核工作台时，它会在人工确认后上传、核验文件指纹并更新两个目录。若手动维护，请先运行 `approve`，然后根据生成的 `releaseTag` 和 `file` 发布。仅在分组尚不存在时创建分组，保持加载器为最新正式版。下面使用第 101 号投稿举例。

```powershell
gh release view mods-2
# 仅在分组不存在时运行下一条
gh release create mods-2 --target main --prerelease --latest=false --title "RoadLoader Hub · MOD 文件 2" --notes "审核通过的 MOD 文件"
gh release upload mods-2 .review/packages/yourname.hello-1.0.0.zip
gh release view mods-2 --json assets --jq '.assets[] | {name,size,digest}'
```

确认文件名、大小和 SHA-256 都符合 `catalog-v2.json` 再提交两份目录。禁止覆盖同名附件。若上传后更新目录失败，重新审核时可复用指纹完全一致的文件。`check` 离线核对本地文件和目录，对本机没有副本的大包会明确标记。不要提交 `.review`。

## 资源核对

投稿不按资源扩展名筛选。模型和自定义二进制资源按原样打包。核对用途、资源来源和必要性。后台未预览的内容请在隔离环境中检查。预检通过不代表游戏能直接解析对应格式。

## 版本维护

- 更新按同样流程，不能冒用其他投稿人的 ID。默认保留旧版 ZIP 供回退。客户端不会覆盖已安装的旧目录。
- 下架时从 docs/catalog-v2.json 和旧版兼容目录删除记录，核对反向依赖，删除需停止分发的 ZIP，再运行检查并提交。保留下架工单，接受同名作品前核对原作者。严重问题还需单独处理可访问的原始附件和旧版本。
- 审核使用接口的作品时核对 `apiVersion`。API v1 对应数字 `1`，缺少该字段时兼容早期插件。检查入口是否处理旧加载器、菜单、缺失依赖和切换场景。移植作品须保留原作者，另外标明移植者。
- 更新开发模板时先修改 `docs/develop/kit.js`，在仓库根目录运行 `node tools/sdk.mjs --write` 同步 `examples/demo.*` 与 `docs/develop/samples`。保持引用的素材、脚本版本和离线打包清单一致。测试网页和离线版能生成同一个 ZIP，再到独立的游戏副本中验证。
- 更新加载器时按 [构建说明](loader/README.md) 从仓库源码构建，把加载器和独立开发套件两个 ZIP 复制到 `docs/files`，同步页面链接、版本号和 `RELEASE.md` 中的 SHA-256。运行下列测试后再更新 GitHub Release。不要把游戏本体、override.cfg、个人配置或密钥放入仓库。

## 本地检查

```powershell
python -m unittest discover -s tests
python tools/hub.py check
node tools/sdk.mjs
node --test tests/site.test.mjs tests/sdk.test.mjs
python -m http.server 8080 --directory docs --bind 127.0.0.1
```

使用 Node.js 22 或更高版本。浏览器访问 http://127.0.0.1:8080/ 。本地测试不向公开 Issues 提交数据。
