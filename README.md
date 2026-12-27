# 拍照识物（套壳 iOS App）

SwiftUI + WKWebView 全屏套壳「拍照识物学英文」空间，编译为未签名 IPA，
用 AltStore / SideStore 自签安装测试。

- Bundle ID：`com.kalpa.photoenglish`
- App 名：拍照识物
- 最低系统：iOS 16（iOS 26 自动启用 Apple 液态玻璃 Liquid Glass，
  低版本回退 ultraThinMaterial 玻璃质感；编译需 Xcode 26 SDK）
- 工程生成：XcodeGen（`project.yml`），不提交 `.xcodeproj`

## 空间链接（不写死在代码里）

代码里没有任何真实链接。首次启动会显示粘贴链接页：把空间的分享链接
（https:// 开头）粘贴进去点「打开」，链接存入本机 UserDefaults，
之后启动直接全屏打开。粘贴整段分享文案也可以，会自动提取其中的链接。

更换链接：点页面右下角的链接小按钮（或加载失败页的「更换链接」），
重新粘贴即可。链接只存在安装这台手机上，不进代码仓库。

## 编译未签名 IPA

### GitHub Actions（推荐）

把本目录推到 GitHub 仓库，push 到 `main`/`master` 或手动触发
「Build unsigned IPA」workflow，在 run 的 Artifacts 里下载 `no-sign-ipa`，
解压得到 `no-sign.ipa`。

### 本地 Mac

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project PhotoEnglish.xcodeproj -scheme PhotoEnglish \
  -configuration Release -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
mkdir Payload
cp -R build/Build/Products/Release-iphoneos/PhotoEnglish.app Payload/
zip -r no-sign.ipa Payload
```

## 功能

- 液态玻璃 UI：渐变光晕衬底 + 玻璃卡片/输入框/按钮/图标徽章，
  深色模式适配，入场与状态动画过渡（`PhotoEnglish/GlassStyle.swift`）
- 首次启动粘贴空间链接（https 校验），本地保存，下次直达；右下角按钮可更换
- 全屏 WKWebView 加载空间链接，持久化 cookie / localStorage
- 相机、相册、麦克风权限用途说明（中文）；网页 getUserMedia 自动授权
  （系统层仍会弹权限确认）
- 下拉刷新、加载失败重试页、安全区适配（顶部避开灵动岛）
- target=_blank 链接在 App 内打开，前进/后退手势
