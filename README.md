# G-Update

只做一件事的 Android App：盯着 GitHub 仓库，告诉你跟的软件出了新版本。

从 KeiOS 的 GitHub 版本追踪模块独立重写，去掉系统工具、BA 内容页、Droid 源管理，只留三页：「软件更新」盯追踪列表，「Fork 跟进」看自己的 fork 落后上游多少并能一键跟进，「发现」搜 GitHub 上的开源应用。零第三方依赖、不用 Gradle，自建 aapt2 / javac / d8 / apksigner 构建链，APK 约 276 KB。

- 包名 `com.gupdate.app`，minSdk 26 / targetSdk 35，当前 1.13.52（versionCode 94）
- 导出清单：`gupdate-tracks-yyMMdd-HHmm.json`（`gupdate.github.tracked/v4`，字段与 KeiOS v4 相同，双向可读）

## 功能

- 三页：底栏浮动胶囊切「软件更新」/「Fork 跟进」/「发现」，Fork 页那枚「一键更新」按胶囊实际高度摆在它上面，同一个 Activity 里切，滚动位置和选中态都不丢。
- 版本追踪：GitHub 仓库 / Release 检测，稳定版与预发行分开计数，失败单列。默认已安装优先排序。
- **批量更新**：有新版时搜索框下方出现「有 N 个更新可用 · 全部更新」。内置下载走串行队列（一条下完再放下一条，镜像回退 / 进度通知 / 失败原因都按单条那套走）；外部下载模式下给一张清单，一行一个跳浏览器，装完点下一个。
- 添加项目：主列表菜单与 StarList 标题栏共用一个粘贴框，仓库 / 用户主页 / 星标列表链接都能认，边输边显示识别结果；加仓库前先探一次存在性，加完立刻单独检测。从别的应用分享链接过来走同一条路。
- 筛选：标题卡内一行分段控件——全部 / 稳定 / 有更新 / 失败 / 预发，点即生效；上面四个数字胶囊也是入口，点一下筛过去、再点一下回全部，筛选中总数显示为「可见 / 总数」。
- 包名绑定：安装包文件名常与 App 名不符（`EdgeX-16-2.6.0.apk` vs `Edge`），绑定走「已安装应用 + 相似度打分」，≥55 分标 ★ 推荐。
- 版本比较：数字段逐段比、缺段视 0，`16-2.6.0` 与 `2.6.0` 判同。
- 检测：打开即自动检查一次（可在菜单关掉，开关同时管两页），手动下拉再查一次；Atom 先行不耗配额，tag 没变就直接用缓存，变了才调 `/releases`；ETag/304 + keep-alive 连接复用 + 并发 6；额度耗尽自动切 Atom 兜底。
- Fork 跟进：拉自己的 fork，`/compare` 算落后多少提交（4 路并发），可一键 `merge-upstream` 或 dispatch workflow，支持中途取消。整轮有 150 秒兜底，某条请求挂住就按超时收尾并标出没比完的那几条。另有「仓库」批量选源和「打包清单」看 `release-targets.json`。
- 发现：首次切到这一页才联网搜 GitHub（冷启动零额外请求），首次进入是热门的 Android 项目，搜到之后本地按「名字完全等于 / 前缀 / 包含 / 只在描述里」重排，底部「加载更多」按页往下翻。
- 后台：检测期间持有 `dataSync` 前台服务，切后台不会被冻结；检测结束立即释放。
- 通知：独立渠道 + 单项目通知 + 汇总，HyperOS 焦点通知 / 超级岛按能力开关；前台服务通知走单独低优先级渠道。
- 下载：有 Token 走自带下载器（自己处理 302，凭据只发给 api.github.com，能下私有仓库的资产），没 Token 走 DownloadManager；未授权先引导，回来自动续下，多 APK 按架构打分；菜单里可切成「外部下载器」，直链交给系统浏览器。
- **失败可解释**：系统下载器的 `COLUMN_REASON` 翻成中文（HTTP 403/404、空间不足、写文件失败、被系统拦截、重定向过多…），toast 与通知都带这句；换镜像时说明原因，直连加两个镜像全挂后自动把链接交给浏览器。
- **下载完直接装**：可在「检查与下载」里打开，省掉每次「现在安装？」；签名不符、包名不一致这类异常仍先说明再决定。
- **流量与缓存**：设置里可开「仅 Wi-Fi 下载」，开着时移动网络不下载；关着时移动网络上只问一次包多大。检测缓存能看到占用、可一键清空。
- 检测历史：记时间、成功/失败数，以及这次哪几个仓库出了新版。
- 调试：菜单「调试」面板摊开机型、系统版本、当前设置，可复制或导出 `.txt`。
- StarList：我的 stars / 他人公开 / 分类链接，四档质量判定，已追踪不列出，筛后批量导入。
- 外观：边到边 + 透明系统栏（关系统遮罩，无黑条），弹层用 RenderEffect 实时模糊做玻璃，API 31 以下自动降级。
- 主题：深色 / 浅色 / 跟随系统。权限体检：逐项检测一键跳设置。
- 备份与恢复：整个 App 的配置（设置、清单、清单页偏好、Token）导成一个 JSON，导入即恢复。导入前会列出与本地定义不同的条目，可以选「只新增」或「覆盖 N 条」，检测结果不会被覆盖掉。

## 构建

需要 JDK 21、platform-35、build-tools 35，路径常量在 `build.sh` 顶部：

```
bash build.sh
```

输出 `G-Update-<version>.apk`。签名 keystore 不入库（发布私钥不应公开）。

一次跑完本地所有守门（结构规则 → 行数上限 → 纯 JVM 测试 → 构建）：

```
bash tools/check.sh
```

## 目录

```
src/com/gupdate/app/   无第三方依赖，单文件上限 3500 行（tools/size-check.py 只拦新增）
res/                   布局、drawable、深浅两套颜色 token
test/                  纯 JVM 测试（版本比较、StarList 分类器、链接解析、导入合并、说明纯文本化、发现页重排）
tools/                 bump.sh / scan.py / contrast.py / size-check.py / rules.py / check.sh
.github/workflows/     ci.yml（规则+行数+测试）；build-gupdate.yml 在 main 上编包
AndroidManifest.xml
build.sh
AGENTS.md              工程地图、硬规则与真机冒烟清单
docs/说明.md           逐版本变更与取舍理由
LICENSE / NOTICE       Apache-2.0，衍生自 KeiOS
```

`build.sh` 顶部三个路径可用环境变量覆盖（`JAVA_HOME`、`ANDROID_SDK_ROOT` / `ANDROID_HOME`、签名口令 `GUPDATE_KS_PASS`），`GUPDATE_UNSIGNED=1` 只出未签名包。逻辑测试不依赖 Android SDK：

```
bash test/run.sh
```

## 已知问题

- 无 token 且 API 额度耗尽时只剩 Atom：标签和日期准，附件、变更说明、预发布标记缺失，行内会标注「Atom 兜底」。
- 私有仓库的安装包下载成问题：DownloadManager 带不了 `Authorization`，这类资产会 404；填 Token 才走自带下载器。
- 绑定「已安装应用」依赖 `QUERY_ALL_PACKAGES`；上架 Google Play 会被重点审核。
- 界面与交互没有自动化验证（构建机无设备），浅色模式风险最高；1.13.7 之后的版本都没在真机跑过，发版前照 `AGENTS.md` 的冒烟清单点一遍。
- CI 产物未签名（仓库未配签名 secret），对外发的包一律本地签。
- 前台服务在部分系统上需允许「后台运行」才能长时间保活，被系统强制冻结时检测会中断（表现为进度停住，重进应用可继续）。
