# Boreal 使用手冊

[English](guide.md) | [Deutsch](guide-de.md) | [Español](guide-es.md) | [Français](guide-fr.md) | [Italiano](guide-it.md) | [Polski](guide-pl.md) | [Português](guide-pt.md) | [Türkçe](guide-tr.md)<br>
[Русский](guide-ru.md) | [Українська](guide-uk.md) | [Հայերեն](guide-hy.md) | [हिन्दी](guide-hi.md) | [简体中文](guide-zh-Hans.md) | <strong>繁體中文</strong> | [日本語](guide-ja.md) | [한국어](guide-ko.md)

## 開始監測

1. 從[最新版本頁面](https://github.com/NeverStock/Boreal/releases/latest)下載 DMG 和對應的 SHA-256 檔案。打開前請先[驗證磁碟映像檔](../SECURITY.md)。這個實驗版本沒有 Developer ID 簽章，也未經 Apple 公證。請保持 Gatekeeper 開啟。若您不信任來源、檢查碼不符，或 macOS 警告檔案已損毀或含有惡意軟體，請停止安裝。

   將 Boreal 2.30 的兩個檔案都存入「下載項目」檔案夾。在「終端機」執行以下指令，確認結果為 `Boreal-2.30.dmg: OK`。

   ```sh
   cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
   ```

2. 在 macOS 13 或以上版本中打開 DMG，按兩下 <strong>Boreal Installer</strong>。安裝程式預設使用 macOS 的語言。按一下地球圖像即可切換語言。依序選擇「<strong>監測</strong>」→「<strong>安裝 Boreal</strong>」→「<strong>打開 Boreal</strong>」。Boreal 會安裝在 `~/Applications`，無需管理者權限。散熱仍由 macOS 管理。結束安裝程式並退出磁碟映像檔。

按一下選單列圖像。圖表會顯示過去一分鐘的 CPU 和 GPU 溫度。在支援此功能的 Apple 晶片 Mac 上，「<strong>SoC 功耗</strong>」會以瓦特為單位估算晶片目前的耗電功率。讀數不包含 Mac 其他零組件的耗電量，也無法用來判斷電池電量下降的速度。

<strong>0 RPM</strong> 代表感測器回報風扇已停止轉動。橫線代表沒有可用的讀數。無風扇的 Mac 會隱藏這個區塊。請參閱[感測器支援情形](../COMPATIBILITY.md#reading-the-display)。

## 自訂選單列

按一下齒輪圖像或按 <strong>⌘,</strong> 打開「<strong>設定</strong>」。在「<strong>語言</strong>」中選擇「<strong>跟隨系統</strong>」或指定語言。在「<strong>選單列</strong>」中選擇顯示方式。

- <strong>圖像和讀數</strong> — 顯示圖像和即時讀數。如果有晶片功耗讀數，可以單獨隱藏。
- <strong>只顯示圖像</strong> — 保留圖像並隱藏數字。
- <strong>全部隱藏</strong> — 移除選單列項目。若要再次顯示視窗，請從「應用程式」檔案夾重新打開 Boreal。

即使散熱由 macOS 管理，圖像也會跟著轉速最快的風扇轉動。如果沒有任何感測器回報大於零的轉速，圖像就會停止轉動。隱藏圖像、顯示器進入睡眠或開啟「減少動態效果」時，動畫會暫停。若 Boreal 無法確認 macOS 已接手控制風扇，會優先顯示警告。

關閉最後一個視窗後，負責視窗的程序會結束，監測仍會繼續。按 <strong>⌘Q</strong> 可結束 Boreal。

## Mac 是否正在降頻？

按一下圖表下方的「<strong>降頻</strong>」，即可查看 macOS 的溫度狀態、CPU 速度與排程限制，以及 GPU 因過熱而受到的限制。可用資訊依機型而異。

| 狀態 | 說明 |
| --- | --- |
| <strong>未偵測到</strong> | 目前沒有跡象。短暫的效能下降或單一核心受到限制時，系統可能偵測不到。 |
| <strong>取樣中…</strong> | Boreal 正在建立供比較用的效能基準。 |
| <strong>正在降頻</strong> | macOS 回報散熱壓力已達嚴重或危急程度，影響了效能。 |
| <strong>正在降頻 (GPU)</strong> | GPU 溫度控制器回報效能受到限制。 |
| <strong>效能下降</strong> | 高負載時，同一組忙碌的核心多次以較低的效能等級運作。 |
| <strong>可能降頻 (CPU)</strong> | 效能下降時系統散熱壓力也在上升，或 CPU 溫度偏高時效能持續偏低。這是推估結果。 |
| <strong>已確認 CPU 受限</strong> | macOS 回報 CPU 速度或排程上限低於 100%。電源管理也可能造成這種情況。 |
| <strong>暫無資料</strong> | 無法取得讀數。 |

在 `Mac17,9` 上，「<strong>CPU 負載偵測</strong>」是實驗性功能。有負載時約每 4 秒檢查一次，溫度偏高時約每 2 秒檢查一次，低負載時暫停。綠色表示未偵測到異常，黃色表示效能下降，橘色表示可能降頻，紅色表示已確認 CPU 受限。摘要會優先顯示系統散熱壓力及 GPU 限制。詳細資訊中僅出現「<strong>CPU 限制訊號</strong>」並不足以證明效能已下降。

在風扇控制設定檔已通過驗證的 Mac 上，溫度較低時，圖表可能約每 2 秒更新一次，同時顯示兩次取樣結果。每次取樣仍會執行控制與診斷。負載升高、出現警告或控制模式變更時，畫面會立即更新。只安裝監測功能時，更新頻率維持不變。

只有在視窗顯示時才會執行額外的 CPU 檢查。單憑溫度升高不會觸發降頻提示。請參閱[訊號來源與限制](../COMPATIBILITY.md#throttling-signals)。

## 實驗性風扇控制

「<strong>監測與風扇控制</strong>」僅支援以原生 arm64 模式執行、機型識別碼為 `Mac17,9` 的 M5 Pro MacBook Pro。這項功能需要另外安裝並取得管理者授權。請先閱讀[設定與復原指南](../CONTROL.md)。日常使用及回報相容性時，請選擇「<strong>監測</strong>」。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/guides/zh-Hant-dark.png">
    <img src="../images/guides/zh-Hant-light.png" width="480" alt="使用模擬讀數的風扇控制面板，臨界值為 85 °C，開啟提前啟動，在 77 °C 時交還給 macOS">
  </picture>
</p>

開啟「<strong>自動散熱</strong>」，將「<strong>主要臨界值</strong>」設為 75、80 或 85 °C。啟用自動交還後，溫度連續 10 秒未超過交還溫度，Boreal 就會將控制權交還給 macOS。若負載再次上升，檢查最多會延長 3 秒。關閉自動交還後，單靠降溫不會交還控制權。若要手動交還，請關閉「<strong>自動散熱</strong>」，並確認 macOS 已接手控制風扇。

「<strong>交還給 macOS</strong>」旁的開關可開啟或關閉自動交還。按一下溫度並輸入整數。按 <strong>Return</strong> 或移開焦點即可儲存，按 <strong>Esc</strong> 則取消。輸入無效時會還原先前的數值。主要臨界值為 85 °C 時，可在 55–84 °C 之間以 1 °C 為單位調整。變更主要臨界值時，兩者的溫差會維持不變。

[風扇曲線](../images/guides/zh-Hant-curve.png)以 CPU 和 GPU 兩者中較高的溫度為準。例如，主要臨界值為 85 °C、交還溫度為 77 °C 時，若晶片功耗連續 3 秒達到或超過 35 W，「<strong>提前啟動</strong>」模式可在 78 °C 時開始散熱。

曲線決定風扇如何因應溫度變化。晶片原廠的溫度限制維持不變。實際最高溫度取決於負載和散熱能力。請參閱[三分鐘 M5 Pro 測試](benchmark.md)，比較溫度、效能和風扇轉速。

## 檢查更新

從 2.30 版起，Boreal 執行時每天檢查一次 GitHub 上的穩定版本。若要停止自動檢查，請在設定中關閉「<strong>每天檢查更新</strong>」。若要手動檢查，請在設定中選擇「<strong>檢查更新…</strong>」，或用滑鼠右鍵按一下選單列圖像並選擇相同指令。使用 2.29 或更早版本時，請先[手動下載安裝程式](https://github.com/NeverStock/Boreal/releases/latest)一次。

1. 檢視版本號碼、檔案大小和更新說明。說明會保留 GitHub 發布時使用的語言。選擇「<strong>稍後</strong>」可延後更新，選擇「<strong>在 GitHub 上檢視</strong>」可檢視詳細資訊。
2. 選擇「<strong>下載</strong>」。Boreal 會將 DMG 的大小和 SHA-256 與 GitHub 的版本資料比對。相符時可確認檔案完整，但無法驗證發布者的身分。請閱讀[安全性說明](../SECURITY.md#release-checks)。
3. 若您信任這個版本，請按一下「<strong>打開安裝程式</strong>」。Boreal 會再次驗證映像檔，然後要求 macOS 打開安裝程式。請保持 Gatekeeper 開啟。若出現惡意軟體或檔案損毀的警告，請停止操作。
4. 若有使用風扇控制，請先依照[受保護安裝的升級步驟](../CONTROL.md#set-up-from-the-disk-image)操作，確認 macOS 已接手控制風扇。按 <strong>⌘Q</strong> 結束 Boreal，再選擇「<strong>更新 Boreal</strong>」。替換受保護的檔案需要管理者授權。重新打開 App，結束安裝程式並退出映像檔。

## 更新、還原與移除

請保留一份可信任的 DMG。以下步驟適用於安裝在 `~/Applications` 的「<strong>監測</strong>」模式。若安裝受保護，請參閱[系統復原指南](../CONTROL.md)。

- 結束 Boreal，[驗證新映像檔](../SECURITY.md)，打開 <strong>Boreal Installer</strong> 並選擇「<strong>更新 Boreal</strong>」。舊版本會儲存在 `~/Applications/.Boreal.previous`。下次更新前請將這份備份移至其他位置。
- 結束 Boreal，在安裝程式中選擇「<strong>動作</strong>」→「<strong>還原更新</strong>」。目前的版本會成為備份。
- 關閉「<strong>登入時打開</strong>」，結束 Boreal，然後選擇「<strong>動作</strong>」→「<strong>移除 Boreal…</strong>」。偏好設定和備份會保留。

## 回報相容性

選擇 [Issues → New issue → Mac compatibility report](https://github.com/NeverStock/Boreal/issues/new?template=01-mac-compatibility.yml)。我們特別需要無風扇 Mac 和搭載 Intel 處理器的 Mac 的報告。請依照[回報指南](../COMPATIBILITY.md#share-a-result)填寫，切勿提供序號、使用者名稱或其他個人資料。

[回到 Boreal 首頁](../README.md) | [版本說明](../CHANGELOG.md) | [回報安全性問題](../SECURITY.md#reporting)
