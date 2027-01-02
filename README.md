# 拍美美 PaiMeiMei（iPhone 17 Pro 原生版）

SwiftUI + AVFoundation（builtInTripleCamera）+ CoreMotion 60Hz 水平儀，搭配 Cloud Run 後端（gemini-helium，思考 LOW）的 6 維度網圖導演。

- 專案由 XcodeGen 產生（`project.yml`），不提交 `.xcodeproj`。
- 推到 main 會由 GitHub Actions 在雲端 Mac 編譯 `PaiMeiMei-unsigned.ipa`（Actions → 最新一次 run → Artifacts）。
- 未簽名 IPA 用 Sideloadly（Windows）以自己的 Apple ID 簽名安裝。
- App 內沒有任何 API Key；後端 `POST /api/eye` 由 Cloud Run 環境變數持有金鑰。
