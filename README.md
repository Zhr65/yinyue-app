# 音乐播放器（Flutter）

客户端内置音源的音乐播放器：搜索、播放、歌词、登录全部由用户设备直连音乐平台，不经过自建服务器。

## 视觉：对齐 Coda

- 纯黑底 + `#EC4949` 强调色 + 极淡冰蓝光斑，无多套主题切换。
- 「我的」页复刻 Coda 的 `SettingsView` / `MusicAccountsSection`：平台渐变账号卡 + 圆形勾选/减号标记、分组 Form 行（账号管理 / 体验 / 内容与能力 / 实验性功能 / 关于）。
- 登录复刻 Coda 的 `LoginSheet` / `LoginQRCodeFrame`：平台切换 + 白色 208×208 圆角 14 二维码框 + 状态文案 + 刷新按钮。
- 底栏与迷你播放器为 Coda 玻璃胶囊。

## 实验性功能（逆向自 TuneFreeNext 4.3.9）

来自 `appearance_settings_page.dart` 与 `app_preferences_controller.dart` 的 Beta 区块，四项开关均已接线并真实生效：

| 开关 | 偏好键 | 效果 |
|---|---|---|
| 动态流体背景 | `.experimental_fluid_background` | 背景随当前封面主色流动 |
| 动态歌曲封面 | `setDynamicArtwork` | 大封面缓慢扫过柔光 |
| 音乐节奏响应 | `setRhythmReactive` | 播放时背景光晕随状态脉动 |
| 液态玻璃导航 | `.experimental_liquid_glass_chrome` | 底栏与迷你播放器增强模糊与反光 |

页面附有原始提示：「实验性视觉效果可能会增加设备耗电与发热。」

## 音源（客户端直连）

| 平台 | 搜索 | 歌曲地址 | 歌词 | 登录 |
|---|---|---|---|---|
| 网易云音乐 | weapi | weapi（128k / 320k / 无损按可用档位） | weapi | 扫码 |
| QQ 音乐 | search_for_qq_cp | musicu vkey（登录后可取高音质；未登录 128k 试听） | fcg_query_lyric | 扫码 |
| 酷我音乐 | search.kuwo.cn | antiserver | songinfoandlrc | 无需登录 |

- 网易云加密（AES-128-CBC / ECB、RSA、MD5）在 `lib/core/crypto.dart` 纯 Dart 实现。
- QQ 扫码登录流程（ptqrshow → ptqrlogin → OAuth → musicu QQLogin）移植自 Coda，登录态以 Cookie 仅保存在本机。
- 网易云扫码登录使用 eapi `login/qrcode/unikey` + `login/qrcode/client/login`。

## 构建 iOS IPA

IPA 必须在 **macOS + Xcode** 上签名打包（Windows 无法生成）。iOS 工程已配置好 ATS 例外与后台音频，在 Mac 上执行：

```bash
cd D:\AI\coda\app   # 或对应的 macOS 路径
export TEAM_ID=你的AppleTeamID
bash Scripts/build-ios-ipa.sh ad-hoc
```

产物：`build/ios/ipa/Runner.ipa`。也支持 `development` / `app-store`。

## 构建 Android APK

```powershell
cd D:\AI\coda\app
$env:JAVA_HOME = 'D:\JAVA\JDK'
flutter build apk --debug
```

产物：`build\app\outputs\flutter-apk\app-debug.apk`。

## 注意

- 平台 Cookie 存在 SharedPreferences，仅本机使用；播放请求由用户设备直接发往平台。
- 曲库与会员权益由各音乐平台决定：登录后能播 VIP 曲目，未登录时 QQ 通常只有试听片段。
- 多人同时使用时各平台仍可能按 IP / 账号做风控，这是平台侧策略。
- 当前未接入汽水音乐（原生 Guard 签名尚未闭环）。
