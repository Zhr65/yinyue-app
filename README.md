# 音乐播放器（Flutter）

内置音源的音乐播放器。UI 按 Coda 的设计语言实现，音频直连第三方 CDN。

## 现在有什么

```
lib/
├── main.dart                   应用入口 + 底部 Tab 导航 + 迷你播放条
├── core/
│   ├── config.dart             服务器地址和 token（默认值在这里改）
│   ├── models.dart             Track / PlayInfo
│   ├── api.dart                与后端通信（搜索 / 取流 / 封面）
│   ├── player.dart             播放器服务（just_audio + 封面取色）
│   └── theme.dart              设计令牌，数值取自 Coda 的 Theme.swift
├── shared/
│   └── glass.dart              玻璃态表面 + 底部 Tab 栏
└── features/
    ├── search_screen.dart      搜索页
    ├── player_screen.dart      播放页（聚焦歌词方案）
    ├── lyrics_view.dart        歌词组件（模糊分层 + 逐字扫光）
    └── settings_screen.dart    设置页（服务器 / token / 连接测试）
```

## 三个设计创新点

**① 歌词模糊分层**

主流播放器用「降低透明度」区分非当前行。这里改成**高斯模糊**：

| 距离 | 字号 | 模糊 | 透明度 |
|---|---|---|---|
| 当前行 | 26pt | 0 | 1.0 |
| 相邻 1 行 | 19pt | ~0.95px | 0.44 |
| 相邻 2 行 | 17pt | ~1.4px | 0.28 |
| 更远 | 17pt | ~2.2px | 0.16 |

越远越虚，像镜头对焦，比单纯变淡更聚焦。

**② 逐字扫光**

当前行按演唱进度从左到右点亮，用 `ShaderMask` + 渐变遮罩实现。

**③ 进度条段落点**

进度条上 6 个小圆点标记段落（主歌/副歌/间奏），播到时点亮。

## 保留 Coda 的部分

| 元素 | 参数 |
|---|---|
| 玻璃底栏 | 高 58 / 圆角 29 / 距底 6 / 面透明度 0.14（暗） |
| 页面边距 | 20 |
| 封面圆角 | 22 |
| 播放键 | 62pt 白色圆形 |
| 玻璃模糊 | `BackdropFilter` sigma 24-28 |

全部数值在 `core/theme.dart` 的 `Tok` 类里，改一处全局生效。

## 怎么跑起来

**第 1 步：装 Flutter**

```powershell
# Windows，用 winget（推荐）
winget install --id=Google.Flutter -e

# 或者手动下载
# https://docs.flutter.dev/get-started/install/windows
```

装完验证：

```powershell
flutter doctor
```

**第 2 步：生成平台目录**

我手写了 `lib/`，但 `android/` 和 `ios/` 需要 Flutter 生成（因为包含大量模板文件和签名配置）。

```powershell
cd D:\AI\coda\app
flutter create . --org com.yourname --project-name yinyue
```

这会补齐 `android/`、`ios/`、`web/` 等目录，**不会覆盖你已有的 `lib/` 和 `pubspec.yaml`**。

**第 3 步：装依赖**

```powershell
flutter pub get
```

**第 4 步：跑**

```powershell
# 看有没有设备
flutter devices

# 跑（需要手机开 USB 调试，或启动模拟器）
flutter run
```

## 改服务器地址和 token

两个地方：

**① 编译前进 `lib/core/config.dart` 改默认值**

```dart
static const String defaultServer = 'http://47.109.90.1:8001';
static const String defaultToken = '24f1bd1d50e2e9a74c8463ac';
```

**② 装好 App 后在「设置」页改**（会存到本地，重启生效）

## 打包

**Android APK**（不需要签名配置就能出 debug 包）

```powershell
flutter build apk --debug
# 产物：build\app\outputs\flutter-apk\app-debug.apk
```

装到手机：把 APK 传过去，允许「未知来源」安装。

**iOS**（需要 Mac）

```powershell
flutter build ios --no-codesign
```

## 已知限制

**① 歌词还没接通**

`player_screen.dart` 里 `PlayerScreen(lyrics: [])` 传的是空列表。后端有 `/api/lyrics/<id>` 端点，但客户端还没调。

接法：搜索页点歌时，先请求歌词，解析成 `List<LyricLine>`，再传给播放页。

LRC 解析函数已经写好（`lyrics_view.dart` 的 `parseLrc`）。

**② 搜索慢**

5-20 秒。因为后端要多源并行查询。UI 有明确的加载提示。

**③ 背景是简化版**

真正的「封面取色 + 流动」在 `_FluidBackground` 里，但流动幅度比 Coda 保守。要更华丽可以调整动画参数。

**④ 没有后台播放**

`just_audio` 本身支持，但需要配 `audio_service` 和平台权限。当前版本切到后台会暂停。
