# iOS 打包与安装说明

当前主力开发机是 Windows，无法直接编译 iOS 原生工程。仓库已经补齐 macOS 上的未签名 IPA 构建入口，推荐使用 GitHub Actions，不必在本地安装 Xcode。

## 方式一：GitHub Actions（推荐）

工作流：`.github/workflows/build-ios.yml`

1. 把当前分支推送到 GitHub 仓库。
2. 在仓库的 **Actions → Build iOS → Run workflow** 手动触发（只有仓库拥有者可执行）。
3. 等待任务完成，下载 Artifact `musicfree-ios-unsigned`。
4. 解压后得到：
   - `MusicFree-v<版本号>-unsigned.ipa`
   - `SHA256SUMS.txt`

工作流会执行：

工作流使用 GitHub 的 `xcode-27` macOS runner 镜像（macOS 27 + Xcode 27，对应工程需要的 iOS 27 SDK）；遇到 GitHub 托管 macOS 机器容量不足时，任务可能在排队约 15 分钟后被自动取消，需要重新触发。

- 拉取 TagLib 子模块
- `npm ci`
- 在 `ios/` 执行 `pod install`
- 调用 `scripts/build-ios-ipa.sh`
- 上传未签名 IPA，保留 30 天

该流程不会发布 Release，也不会使用或上传 Apple 签名证书。

## 方式二：本地 Mac

需要 macOS、Xcode、Node.js ≥ 22.22.1、CocoaPods 和 Ruby。

```bash
npm ci
cd ios && pod install && cd ..
bash scripts/build-ios-ipa.sh
```

产物位于 `build/ios/dist/`：

```text
build/ios/dist/MusicFree-v<版本号>-unsigned.ipa
build/ios/dist/SHA256SUMS.txt
```

脚本使用 `CODE_SIGNING_ALLOWED=NO` 构建，不依赖开发者证书。

## 安装到自己的 iPhone

未签名 IPA 不能直接安装，需要用 SideInstaller 或 SideStore 以个人 Apple ID 签名：

1. 把 `.ipa` 传到 iPhone 的“文件”App。
2. SideInstaller 选择自定义 IPA，或把 IPA 放入 `文件 → 我的 iPhone → SideInstaller` 后从应用内安装。
3. 免费 Apple ID 签名有效期为 7 天，同时最多 3 个 App；需要定期续签。

SideInstaller 版本要求：

| iOS 版本 | 是否需要电脑 |
|---|---|
| iOS 27 及以上 | 不需要，手机自配对 |
| iOS 17.4 – 26.7 | 首次需要电脑生成或获取配对文件 |
| iOS 17.4 以下 | 不支持 |

## 注意

- 首次运行 GitHub Actions 时如果 Xcode 或 CocoaPods 版本组合不兼容，需要按日志调整工作流或 Podfile。
- 真机安装后如果启动闪退，优先检查 SideInstaller 是否使用了正确的签名证书和 bundle ID `fun.upup.musicfree`。
- 当前仓库的本地播放直出改动只面向 Android；iOS 原生播放代码未改动。