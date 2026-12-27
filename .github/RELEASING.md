# 编译与发布规范

## 合并与发布

1. 普通 PR 逐个合并。每个 PR 的最新提交须通过 `CI / Analyze and test Flutter`，合并后等待对应 `master` 提交的 `Build Android and iOS` 成功，再处理下一个 PR。
2. 推送到 `master` 后，工作流先对该提交运行 CI，再按分配标签时的 UTC 月份生成 `vYYYY.M.PATCH`。月份不补零，每月首版用 0，同月取已有最大 PATCH 加 1，范围为 0–9999。重跑时复用该提交已有的 CalVer 标签。工作流用内置令牌创建标签并在同一次运行中继续发布。
3. 手动推送有效 CalVer 标签也会触发对应提交的 CI 和打包。两个安装包都通过校验后，工作流创建 Release 并生成发布说明，或更新已有 Release 的同名附件。工作流检查该 Release 恰有两个预期附件，且各自都有 GitHub 提供的 SHA-256 摘要。
4. 发布失败时，从 `master` 手动运行 `Build Android and iOS`，在 `release_tag` 填写已推送的 CalVer 标签重试。

## 构建与产物

- 临时验收从待验收的分支手动运行 `Build Android and iOS`，留空 `release_tag`。工作流使用该提交的 `pubspec.yaml` 版本，产物保存在该次 Actions 运行中。Android 构建需要仓库的签名 Secrets。
- 应用版本和文件名使用同一个不带 `v` 的版本。Android `versionCode` 和 iOS `CFBundleVersion` 使用公式 `6 + ((YYYY - 1000) × 12 + M - 1) × 10000 + PATCH`。同一版本重跑时构建号固定，随 CalVer 递增，旧版最大构建号为 5。更新 `pubspec.yaml` 的基线版本时同步更新 `+` 后的构建号。
- 标签 `v2026.12.0` 产出 `Comics-android-arm64-2026.12.0.apk` 和 `Comics-ios-arm64-unsigned-2026.12.0.ipa`。APK 校验 `arm64-v8a` 架构和发布证书，IPA 校验主程序为 ARM64 且应用未签名。
- 校验下载文件时，将本地计算的 SHA-256 与 GitHub Release 资产的 `digest` 字段比较。禁止生成或上传 `SHA256SUMS.txt`。
- 增加桌面发行目标时，macOS 使用带 `Applications` 快捷方式的 DMG，Windows 使用 EXE 安装器，Debian/Ubuntu 使用 DEB。文件名按实际架构标记。先运行只构建的工作流，在每个目标平台分别验证安装、启动和卸载或移除，再单独开安装包 PR，依次等待 PR CI 和合并后的主分支 CI。
