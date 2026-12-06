# G-Update 控制面（main 分支）

这个分支只放「G-Update 手机端要用到的控制面文件」，不含 App 源码（App 源码在 `gupdate` 分支的 `gupdate/` 目录）。

## 里面有什么

| 文件 | 作用 |
| --- | --- |
| `release-targets.json` | 打包清单：手机端「Fork 跟进 → 清单」读的就是它，打包工作流也按它出包 |
| `release_builder.py` | 打包核心：下载 fork 源码、识别类型（HA 集成 / 软件 / 模块 / 安卓）、生成资产、创建 Release |
| `.github/workflows/build-android.yml` | 安卓目标构建 APK 并发布到对应 fork 的 Release |
| `.github/workflows/release-forks.yml` | HA 集成 / 软件 / Magisk 模块打包发布 |

## 手机端怎么用

G-Update App → 底栏「Fork 跟进」：

- 点「打包」→ 派发 `build-android.yml`（安卓目标）或 `release-forks.yml`（其余目标）到本仓库，`ref=main`；
- 「清单」页 → 读 `https://raw.githubusercontent.com/shinnaluo/G-Update/main/release-targets.json`。

## 前置条件

- 仓库 Secret `FORK_SYNC_PAT`：classic PAT（`repo` + `workflow`），用于拉取目标 fork 源码、向目标 fork 写 Release。
- 可选 Secret `MIJIA_SIM_KS_PASS`：米家模拟模块 release 签名口令，没配就退回 debug 签名。

## 与旧 fork-hub 的区别

已放弃每日自动检查/自动同步（check-forks、apply-forks、状态 Issue、webhook 通知都不再使用）；更新 fork 由手机端手动「快进」，打包由手机端按按钮派发。