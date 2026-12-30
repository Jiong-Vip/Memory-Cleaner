# Memory-Cleaner（滚）

<p align="center"><strong>简体中文</strong> | <a href="README.en.md">English</a></p>


一键清理。点一下「滚」图标，全屏图片界面显示清理进度，
结束全部后台应用进程，界面显示结果后自动退出回桌面。为 iOS 16
[TrollStore（巨魔商店）](https://github.com/opa334/TrollStore) 打造。

## 工作方式

- 启动即执行：枚举全部已安装应用与运行中进程，按 bundle 路径匹配，
  先 SIGTERM，复查残留再 SIGKILL。
- 清理范围：用户、侧载、巨魔与苹果自带应用；不碰自己、巨魔本体
  和系统进程。
- 结果直接显示在界面上（应用数、进程数、约释放内存），停留约
  1.2 秒后自动退出，不发通知。

注意：iOS 本来就会把挂起应用留在内存作缓存、压力大时自动回收。
杀后台能立刻释放内存，但这些应用下次启动会变慢。

## 安装

从最新 [Release](https://github.com/Jiong-Vip/TrollStore-Memory-Cleaner/releases)
下载 `Gun.ipa`，用巨魔商店安装。普通侧载没有所需权限，无法工作。

## 联系方式

问题与反馈可通过 Telegram 双向机器人联系：[@Drzo_Talk_Bot](https://t.me/Drzo_Talk_Bot)
（消息会转发给我本人；请勿发送密码、Token 等敏感信息。回复不保证时效。）

## 免责声明

- 本项目**与 Apple Inc. 无任何关联，未获其认可或赞助**。
  Apple、iOS、iPhone 为 Apple Inc. 的商标。
- 本软件使用私有 API 与提升权限，仅供个人学习与研究使用。
- 结束其他应用可能丢失其未保存状态。**使用风险自负**，作者不对
  设备、数据或巨魔安装的任何损坏负责。

## 协议

[MITNC-1.1](LICENSE)（MIT + No Capture）。源码可见，非 OSI 开源协议。
