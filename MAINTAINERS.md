# RoadLoader Hub 维护手册

网站由 GitHub Pages 从 main 分支的 /docs 目录发布。加载器和网页读取同一个 catalog.json。GitHub Issues 收件，仓库维护者人工审核。没有服务器密钥，也无需让投稿者拥有仓库写入权限。

## 审核一个投稿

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
git diff -- docs/catalog.json
```

允许的分类为「界面显示」「实用工具」「辅助功能」「车辆」「地图」「其他」。封面默认使用公路图。若作者提供了获授权封面，可另存为 docs/assets/ 下的静态 WebP，并把记录的 cover 改为对应文件名（不带后缀）。原附件指纹为 sourceSha256。维护工具移除 ZIP 附加元数据、统一根目录并重新打包，因此玩家校验的是 sha256。

4. 确认只添加了目标文件，再提交。下例中的文件名要对应新生成的实际名称。

```powershell
git add -- docs/catalog.json docs/files/yourname.hello-1.0.0.zip
git diff --cached --stat
git commit -m "Publish yourname.hello 1.0.0"
git push origin main
```

等待 Pages 构建完成，打开 https://dengjunhe.github.io/RoadLoaderHub/ 核对下载。之后可手动关闭该 Issue。上传者仍可编辑 Issue，不要把描述直接当作终端命令。

## 版本维护

- 更新按同样流程，不能冒用其他投稿人的 ID。默认保留旧版 ZIP 供回退。客户端不会覆盖已安装的旧目录。
- 下架时从 docs/catalog.json 删除记录，核对反向依赖，删除需停止分发的 ZIP，再运行检查并提交。保留下架工单，接受同名作品前核对原作者。严重问题还需单独处理可访问的原始附件和旧版本。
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
