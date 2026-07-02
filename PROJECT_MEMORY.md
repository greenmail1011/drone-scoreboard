# 無人機足球計分板｜專案記憶檔

> 此檔案記錄整個計分板專案的設計決策與技術細節，換帳號或新 session 時直接閱讀此檔即可快速銜接，無需重新溝通。

---

## 一、專案概覽

- **檔案位置**：`/Users/harrypotter/Desktop/無人機足球｜計分/計分板.html`（master）；部署用 `public/index.html`（由部署腳本自動複製）
- **語言**：純 HTML + CSS + JavaScript（單一檔案，無任何依賴需安裝）
- **外部函式庫**：Firebase JS SDK v10.12.0（app-compat + database-compat）＋ qrcodejs（皆從 CDN 載入）
- **跨裝置同步**：**Firebase Realtime Database**（專案 `drone-scoreboard-5231d`，亞洲 asia-southeast1 區）
  - ⚠️ 2026-05-21 更正：本專案**實際使用 Firebase**，先前記憶檔誤記為 MQTT/EMQX，已更正。
- **託管**：Firebase Hosting → https://drone-scoreboard-5231d.web.app

---

## 二、計分規則

### 藍隊（A 隊）
| 代號 | 動作 | 說明 |
|------|------|------|
| A1 | 得分（舉旗） | 大數字得分，左手舉旗手勢 |
| A2 | 進攻違規（搖搖） | 扣分項，不影響大數字，左手搖搖手勢 |
| A3 | 防守違規（舉旗） | 扣分項，不影響大數字，右手舉旗手勢 |

### 紅隊（B 隊）
| 代號 | 動作 | 說明 |
|------|------|------|
| B1 | 得分（舉旗） | 大數字得分，右手舉旗手勢 |
| B2 | 進攻違規（搖搖） | 扣分項，不影響大數字，右手搖搖手勢 |
| B3 | 防守違規（舉旗） | 扣分項，不影響大數字，左手舉旗手勢 |

### 最終得分公式
- 藍隊最終 = A1 − A2 − A3
- 紅隊最終 = B1 − B2 − B3
- **大數字只顯示得分次數（A1 / B1），違規不影響大數字**

---

## 三、UI 版型

### 畫面結構（由上到下）
1. **Header**：標題 + 節數控制 + 同步狀態 + 全螢幕按鈕
2. **Timer Bar**：倒數計時器 + 時長設定 + 開始/暫停/重置
3. **Scoreboard**：左（藍隊大分數 + 扣分計算帶）｜中（:）｜右（紅隊大分數 + 扣分計算帶）
4. **Controls（2 排）**：
   - **上排（score-row）**：A1 藍得分 ｜ B1 紅得分（較大按鈕）
   - **下排（foul-row）**：B3 紅防守違規 ｜ A2 藍進攻違規 ‖ B2 紅進攻違規 ｜ A3 藍防守違規（較小按鈕）
5. **Bottom Bar**：房間碼 + 複製連結 + 重置

### 按鈕顏色對照
| 按鈕 | CSS class | 視覺效果 |
|------|-----------|----------|
| A1 藍得分 | `c-blue` | 深藍實心 |
| B1 紅得分 | `c-red` | 深紅實心 |
| A2 藍進攻違規 | `c-gb` | 藍色透明邊框 |
| B2 紅進攻違規 | `c-gr` | 紅色透明邊框 |
| B3 紅防守違規 | `c-brown` | 棕色實心 |
| A3 藍防守違規 | `c-brown` | 棕色實心 |

### 扣分計算帶（calc-band）
每隊各有一條橫向計算帶，顯示：
`[A1 得分（藍格）] − [A2 進攻（橙格）] − [A3 防守（橙格）] = [最終（白格）]`

---

## 四、手勢文字標示（已移除 SVG 人像）

> 2026-05-21 更新：移除所有按鈕的 SVG 人像圖示，改為純文字 emoji 標示。
> A1（藍得分）與 B1（紅得分）**統一為舉旗（右手）**。

| 按鈕 | 手勢標示 |
|------|---------|
| A1 藍得分 | 🚩 舉旗（右手） |
| B1 紅得分 | 🚩 舉旗（右手） |
| A2 藍進攻違規 | 🚩 搖旗（右手） |
| B2 紅進攻違規 | 🚩 搖旗（右手） |
| B3 紅防守違規 | 🚩 舉旗（左手） |
| A3 藍防守違規 | 🚩 舉旗（左手） |

---

## 五、技術細節

### 狀態物件（JavaScript）
```javascript
const S = {
  a1:0, a2:0, a3:0,       // 藍隊：得分、進攻違規、防守違規
  b1:0, b2:0, b3:0,       // 紅隊：得分、進攻違規、防守違規
  period:1,               // 節數（1–4）
  timerSec:300,           // 當前剩餘秒數
  timerRunning:false,     // 計時器是否執行中
  timerStartAt:null,      // 計時器啟動時間戳（ms）
  timerDuration:300       // 設定時長（秒）
};
```

### 同步機制（Firebase Realtime Database）
- 資料路徑：狀態 `games/{gameId}/state`、歷史 `games/{gameId}/history`
- gameId 存在 URL query string：`?game=XXXXXX`（6 碼大寫隨機）；分享連結／QR／房間碼讓他台加入同一 gameId
- publish：`_stateRef.set(payload)`（120ms debounce）；他台用 `_stateRef.on('value')` 即時收更新
- 計時器同步用 `timerStartAt` 時間戳，各端自行計算剩餘時間，避免時間漂移
- 連線徽章：綠燈用 `.info/connected` 判斷「是否連上伺服器」；另用 `_denied` 旗標確保「規則拒絕讀寫」時徽章誠實顯示紅色錯誤（不會被綠燈蓋掉）

### 🚨 最關鍵陷阱：部署誤傳到錯誤專案（2026-05-21）
- **症狀**：deploy 顯示成功，但 `drone-scoreboard-5231d.web.app` 永遠是舊版（console 一直報 `keepSynced is not a function`、`lastPublishTs before initialization` — 這些是舊崩潰版的錯誤，新版程式碼裡根本沒有）。
- **真因**：`firebase deploy` 把網頁傳到了 `hsinchu-vegan-map`（另一個專案），因為本機 `firebase use` 選中的 active project 蓋過了 `.firebaserc` 的 default。
- **解法（已套用）**：部署腳本一律加 `--project drone-scoreboard-5231d` 強制指定。部署後務必確認終端機印出的 `Hosting URL` 是 `drone-scoreboard-5231d.web.app`。

### ⚠️ 同步失敗排查（2026-05-21 重要）
- **本次真正根因：RTDB 資料庫實例從未建立**。部署時 `firebase deploy --only ...,database` 報錯「haven't created a Realtime Database instance ... run `firebase init database`」。程式碼指向的 `drone-scoreboard-5231d-default-rtdb.asia-southeast1.firebasedatabase.app` 根本不存在，故「一直」無法同步。
  - **解法**：Firebase Console → Realtime Database → 建立資料庫 → **位置務必選 Singapore (asia-southeast1)**（才能對上程式碼 databaseURL；若選 us-central1，URL 會變成 `...firebaseio.com` 而對不上）→ 建好後重跑 `./部署到Firebase.sh` 推送規則。
- **次常見原因：資料庫安全規則過期**。測試模式（test mode）規則是限時的，到期後讀寫全被拒，症狀為「徽章看似已連線，但兩台分數不互通」。
- **永久解法**：規則已寫在 `database.rules.json`，並由 `firebase.json` 的 `database` 區塊掛載，部署腳本以 `firebase deploy --only hosting,database` 一併部署。規則內容：`games/$gameId` 允許讀寫，**無時間限制、不會過期**。
- **快速解法（不重部署）**：Firebase Console → Realtime Database → 規則 → 貼上 `database.rules.json` 內容 → 發布。
- 已修 bug：`recordGame()` / `toggleHistory()` 原本誤用未定義的 `histRef`（應為 `_histRef`），會丟 ReferenceError，已修正並加 null 防護。

### 音效（Web Audio API，無外部音檔）
| 事件 | 函式 | 描述 |
|------|------|------|
| 得分 | `playGoal()` | 三音上升音效 |
| 違規 | `playFoul()` | 低沉鋸齒波 |
| 結束蜂鳴 | `playBuzzer()` | 三響方波 |
| 30 秒警告 | `playWarn()` | 短促提示音 |

### 全螢幕模式
- 按鈕或按 `F` 鍵切換
- 全螢幕時隱藏：controls、bottom-bar、dur-ctrl
- 快捷鍵：`Space` = 計時器開始/暫停，`F` = 全螢幕，`Esc` = 退出全螢幕

---

## 六、重要設計決策（避免重走彎路）

1. **大分數 ≠ 最終得分**：大數字只顯示 A1/B1 得分次數，違規不影響大數字，最終分數另顯示在計算帶。
2. **按鈕排列順序**（由左到右）：
   - 下排：B3（紅防守）→ A2（藍進攻）‖ A3（藍防守）→ B2（紅進攻）
   - 上排：A1（藍得分）｜ B1（紅得分）
3. **得分按鈕在上，違規按鈕在下**（最後確認的版型）
4. **同步用 Firebase Realtime Database**（非 MQTT）：掃 QR code 或傳連結即可多裝置同步。⚠️ 務必確保資料庫規則為永久規則（見 `database.rules.json`），勿用會過期的測試模式規則。
5. **手勢圖示需畫完整人形**：頭部圓形 + 身體 + 兩條手臂 + 兩條腿，並加「左」/「右」文字，左右手必須明確可辨別

---

## 七、待確認 / 可能後續需求

- [ ] 是否需要加 QR Code 分享功能？
- [ ] 是否需要比賽記錄/歷史？
- [ ] 計時器是否要支援倒數結束後自動換節？
- [ ] 是否需要裁判/記分員角色區分（只有某裝置可修改分數）？

---

*最後更新：2026-05-21*
