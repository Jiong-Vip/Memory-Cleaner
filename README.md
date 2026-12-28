# Memory-Cleaner（滚）

<p align="center"><strong>简体中文</strong> | <a href="README.en.md">English</a></p>


一键无界面。点一下「滚」图标，立即结束用户应用的后台进程，
用通知反馈结果，然后自动退出回桌面。为 iOS 16
[TrollStore（巨魔商店）](https://github.com/opa334/TrollStore) 打造。

## 工作方式

- 启动即执行（纯黑启动图、无界面）：枚举已安装用户应用与运行中进程，
  按 bundle 路径匹配，通过内嵌 root helper
  （`com.apple.private.persona-mgmt`）结束这些进程。
- 不碰自己、巨魔应用和系统进程。
- 本地通知反馈清理了几个应用、约释放多少内存。首次打开请允许通知，
  拒绝则静默清理无反馈。

注意：iOS 本来就会把挂起应用留在内存作缓存、压力大时自动回收。
杀后台能立刻释放内存，但这些应用下次启动会变慢。

## 安装

从最新 [Release](https://github.com/Jiong-Vip/Memory-Cleaner/releases)
下载 `Gun.ipa`，用巨魔商店安装。普通侧载没有所需权限，无法工作。

## 免责声明

- 本项目**与 Apple Inc. 无任何关联，未获其认可或赞助**。
  Apple、iOS、iPhone 为 Apple Inc. 的商标。
- 本软件使用私有 API 与提升权限，仅供个人学习与研究使用。
- 结束其他应用可能丢失其未保存状态。**使用风险自负**，作者不对
  设备、数据或巨魔安装的任何损坏负责。

## 协议

[MITNC-1.1](LICENSE)（MIT + No Capture）。源码可见，非 OSI 开源协议。
