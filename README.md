# 音乐（iOS 原生 SwiftUI）

## 外观与交互：TuneFreeNext 4.3.9 + Coda 例外

- **可见外观、页面结构、交互与点击设计几乎全量对齐 TuneFreeNext 4.3.9**：
  - 深灰黑 `#0E0B0E` + 品红 `#FF375F` + 流体红晕背景
  - 发现音乐（每日推荐 Hero / 最近播放横滑 / 为你推荐歌曲行）、资料库（双统计卡 + 2 列封面网格）、我的（统计卡 + 音乐平台行 + 偏好卡片）、搜索（品红描边搜索框 + 热门搜索胶囊）、播放页（大圆角封面 + 白色圆形播放键 + 底部胶囊分段）、歌词页（当前行高亮 + 周围模糊渐隐）、玻璃胶囊迷你播放器（底部细进度线）
- **例外 —— tab 栏与登录 Sheet 沿用 Coda**：
  - 玻璃胶囊底栏，选中项 `#EC4949` 高亮（无圆形底）
  - 扫码登录 Sheet：白色 208×208 圆角二维码框 + 平台切换 + 状态 + 刷新；QQ 支持「QQ 音乐 App」（MQTT WebSocket）与「手机 QQ」（ptlogin2）双通道
- **底层多平台登录对齐 Coda**：多账号模型 `MusicAccount(id: "provider:userID")`、`AccountStore` 支持同平台多账号切换/启用关闭/有效性校验/会员状态、登录数据按 Coda 的 `LoginTransfer(format: "coda-login", version: 1)` 互通导入导出；QQ 扫码走完整 ptlogin2 → OAuth → musicu QQLogin → 资料/会员，网易云扫码走 eapi 并读取账号资料/会员。

## 内置音源（用户 IP 直连，不走自建服务器）

`MusicSources.swift` 并行搜索 + 轮询合并 + 自动切源降级：网易云 weapi/eapi（纯 Swift AES/RSA，见 `Crypto.swift`）、QQ search_for_qq_cp + musicu vkey、酷我 antiserver + songinfoandlrc、GDStudio 星海聚合、汽水 H5。含 429 退避重试与「按歌名+歌手」自愈切源。

## 自动化测试（多层，多轮）

`.github/workflows/build-ios.yml` 的 `core-tests` 是 IPA 构建的前置门槛，`live-tests` 为外网冒烟（数据中心 IP 可能被平台风控，只作信号，不阻塞）。

```bash
bash Tests/typecheck_linux.sh            # Swift 类型检查（iOS 源码 + 桩件）
bash Tests/run_core_tests_linux.sh       # 核心单测（BigInt/RSA/weapi/eapi/Cookie/多账号导入导出）
bash Tests/run_fixture_tests_linux.sh    # 离线夹具（QQ 搜索 / vkey 解析）
bash Tests/run_live_sources_linux.sh     # Swift 真实网络（搜索 / 音频字节流 / 歌词）
python Tests/integration_test.py 5       # Python 交叉验证 5 轮
```

最近实测：类型检查 0 错误；核心单测 28/28；夹具 7/7；Swift 实时源 ALL PASS；Python 5 轮 ALL PASS；CI `core-tests` 与 `build` 成功。
修复记录：网易云二维码改为 CGImage 渲染（不再空白）；QQ 音乐 App 二维码走 MQTT 协议（不再被识别成专辑）；网易云搜索兼容 `artists/album` 并补封面；酷我歌手反转义；跨平台同名歌曲去重；实验性开关持久化并接入动态流体 / 封面扫光 / 音频电平脉动 / 液态玻璃。

## 构建 unsigned IPA

把目录推到仓库后 Actions 在 `macos-15` 执行 `xcodegen generate` + `xcodebuild CODE_SIGNING_ALLOWED=NO` + `zip -qry Yinyue-unsigned.ipa Payload`，下载 artifact `Yinyue-unsigned-ipa`。

未自动化：真机扫码确认（需人手机扫码）与 iOS 签名/安装（需 Apple 开发者签名）。
