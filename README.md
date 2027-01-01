# PoseFrame（拍美美）— 男友救星 × 探店美食 iOS 相機 App

專為「幫女友拍出大長腿美照」與「拍出讓人流口水的探店美食」設計的純本機 iOS 相機 App。使用 Apple 原生 **SwiftUI + AVFoundation + Vision + CoreMotion + Metal CoreImage**，完全離線、極速零卡頓、快門即按即出片。

## 為什麼這版能讓女生滿意？

### 👩 拍女友模式（男友救星）
- **防五五身「大長腿視角偵測」**：即時感測手機俯仰角，男友一旦站高俯拍立刻警告 `⬇️ 俯拍會把腿拍短！蹲低一點`；微仰 4°–15° 時亮綠燈震動。
- **腳尖貼齊底線**：畫面下方專屬「👠 腳尖貼齊這條線・秒變大長腿」參考線，頭頂自動留出網美感空氣比例。
- **防閉眼＋自動抓拍最美瞬間**：Apple Neural Engine 即時偵測眨眼與自然微笑，眨眼提醒不浪費快門；開啟「✨ 自動抓拍」後，視角對了＋睜眼笑開就自動搶拍！
- **男友照唸台詞卡**：不用苦思怎麼指導，直接照畫面唸（如 `「寶貝前腳往前點地，腳尖對齊底線，看我笑一下！」`）＋表情動作提示，現場氣氛直接加分。

### 🍰 拍美食模式（探店必備）
- **45° 甜點特寫 / 90° 整桌俯拍 / 人與美食合照**：內建 90° 雙圓重合水平準心，手機放平對準就變綠震動。
- **零延遲 Metal 光感調色**：內建 **清透日雜**、**奶油韓系**、**焦糖食慾（美食專用）** 與 **原圖**，單例 Metal GPU 非同步出片，絕不轉圈圈。

---

## 如何裝到自己的 iPhone 上？（需要一台 Mac）

> 不需要付費的 Apple Developer 帳號，用一般免費 Apple ID 就能透過 Mac Xcode 裝到自己的 iPhone 使用。

### 方法 A：免打指令（最簡單，直接拖進 Xcode）
1. 在 Mac 的 App Store 免費下載並開啟 **Xcode**。
2. 點擊 **Create New Project** → **iOS** → **App** → **Next**。
3. Product Name 輸入 `PoseFrame`，Interface 選 **SwiftUI**，Language 選 **Swift**。
4. 刪除預設的 `ContentView.swift` 與 `PoseFrameApp.swift`。
5. 把 `PoseFrame/` 內的所有資料夾（`App`、`Models`、`Services`、`Views`）拖進 Xcode 左側專案（勾選 **Copy items if needed**）。
6. 在 **Targets > PoseFrame > Info** 加入相機與相簿權限說明（或直接使用專案內的 `Info.plist`）。
7. 接上 iPhone，在 **Signing & Capabilities** 登入你的 Apple ID，按下左上角 **▶ (Run)** 即可安裝！

### 方法 B：一行指令自動產生 `.xcodeproj`（XcodeGen）
```bash
brew install xcodegen
xcodegen generate
open PoseFrame.xcodeproj
```
