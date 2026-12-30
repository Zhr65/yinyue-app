# 音乐（iOS 原生 SwiftUI）

## 外观与交互：TuneFreeNext 4.3.9 + Coda 例外

- **可见外观、页面结构、交互与点击设计对齐 TuneFreeNext 4.3.9**：
  - 深灰黑 `#0E0B0E` + 品红 `#FF375F` + 流体红晕背景
  - 探索（专属精选红蓝大卡 / 最近播放 / 此刻想听）、资料库（六行入口 / 最近添加）、我的（账户概览 / 统计 / 快捷入口 / 账户分组 / 实验性功能 Beta / 关于与更新）、搜索（搜索音乐 + 红源 / 分类浏览 2 列大图）、播放页（大封面 / 歌名歌手 / 进度条 / 音量 / 歌词·队列·评论）、歌词页（LRC 时间轴随播放进度高亮）
- **例外 —— tab 栏与登录 Sheet 沿用 Coda**：
  - 玻璃胶囊底栏，选中项 `#EC4949` 高亮
  - 扫码登录 Sheet：白色 208×208 圆角二维码框 + 平台切换 + 状态 + 刷新
- **底层多平台登录对齐 Coda**：多账号模型 `MusicAccount(id: "provider:userID")`，支持同平台多账号切换、启用/关闭、有效性校验、Coda `LoginTransfer(format:"coda-login", version:1)` 导入导出。
  - 网易云：eapi 扫码 unikey + 轮询 800/802/803 + 账号资料/会员
  - QQ：QQ 音乐 App（MQTT WebSocket `wss://mu.y.qq.com/ws/handshake`）与手机 QQ（ptlogin2 → OAuth → musicu QQLogin）双通道

## 内置音源（用户 IP 直连，不走自建服务器）

`MusicSources.swift` 并行搜索网易云 / QQ / 酷我并去重；播放原平台直连优先，失败按「歌名 + 歌手」跨平台自愈，顺序为**酷我（VIP 兜底）→ QQ → 网易云** → 末级聚合兜底。纯 Swift 网易云 weapi/eapi（见 `Crypto.swift`）、QQ vkey、酷我 antiserver + 歌词。服务器侧 `lx-ops` 仅做 LX 脚本健康巡检与静态分发，不参与本客户端运行时请求。

## 自动化测试（多层，多轮）

`.github/workflows/build-ios.yml` 的 `core-tests` 是 IPA 构建前置门槛，`live-tests` 外网冒烟（GDStudio / 汽水 H5 为末级观测项，不计失败）。

```bash
bash Tests/typecheck_linux.sh
bash Tests/run_core_tests_linux.sh
bash Tests/run_fixture_tests_linux.sh
python Tests/integration_test.py 2
```

最近实测：类型检查 0 错误；核心单测 28/28；离线夹具 7/7；Python 2 轮 16 项 ALL PASS（网易云 / QQ / 酷我搜索、播放字节、歌词、二维码全通）；CI `core-tests` + `build` 成功。

## 构建 unsigned IPA

推送到 `ios` 分支后 Actions 在 `macos-14` 执行 `xcodegen generate` + `xcodebuild CODE_SIGNING_ALLOWED=NO` + `zip -qry Yinyue-unsigned.ipa Payload`，下载 artifact `Yinyue-unsigned-ipa`。

未自动化：真机扫码确认（需人手机扫码）与 iOS 签名/安装（需 Apple 开发者签名）。
