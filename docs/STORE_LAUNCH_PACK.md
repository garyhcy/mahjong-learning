# Ludi v1.0.1 — Dual-Store Launch Pack (App Store + Google Play)

> 產出日期：2026-12-21  
> 適用版本：`1.0.1`（Bundle / Package ID：`com.ludi.teach`）  
> 所有英文商店文案均嚴格對齊 v1.0 實際已上線功能，不含未開放之線下約戰功能，避免觸發 Apple Guideline 2.1 / 2.3.1 / 3.1.2 拒審。

---

## 1. Apple App Store Connect 文案包（可直接貼上）

| 欄位 | 建議內容 | 字數檢查 |
| --- | --- | --- |
| **App Name** | `Ludi: Learn HK Mahjong` | 22 / 30 |
| **Subtitle** | `Bite-Sized Lessons & AI Table` | 29 / 30 |
| **Primary Category** | Education（Secondary：Games → Board） | — |
| **Promotional Text** | `Master authentic Hong Kong Mahjong from zero to 10-faan hands. Learn tiles, scoring, and strategy in 5-minute lessons, then test yourself at a full 4-player AI table.` | 166 / 170 |
| **Keywords** | `mahjong,hong kong mahjong,learn mahjong,faan,scoring,tile game,practice,cantonese,board game,puzzle` | 99 / 100 |
| **Support URL** | `https://garyhcy.github.io/mahjong-learning/legal/privacy.html`（或專屬支援頁；支援電郵 `ludi.gameandteach@gmail.com`） | — |
| **Privacy Policy URL** | `https://garyhcy.github.io/mahjong-learning/legal/privacy.html` | — |
| **Terms of Use (EULA) URL** | `https://garyhcy.github.io/mahjong-learning/legal/terms.html` | — |
| **Age Rating** | `4+`（**無**真錢賭博、**無**抽獎籌碼、純教育與規則練習） | — |

### App Store Full Description（English）

```text
Learn Hong Kong Mahjong the fun, structured way — even if you have never touched a tile before.

Ludi breaks down authentic Hong Kong Mahjong (3-faan minimum, 10-faan cap, half-discard payout) into bite-sized interactive lessons, targeted drills, and a playable 4-player practice table against AI opponents.

WHAT YOU GET IN LUDI
• Structured Learning Path: Progress step by step from tile recognition (Dots, Bamboo, Characters, Winds, Dragons, Flowers) to winning structures, faan calculation, and real-table tactics.
• Interactive Quizzes & Mistake Review: Practice tile matching, sequence sorting, speed drills, and rules quizzes. Every wrong answer is automatically saved to your Mistake Book for focused review.
• Full Hong Kong Mahjong Practice Table: Play real hands against three AI opponents with chows, pongs, exposed/concealed/added kongs, flower replacement, robbing a kong, bao liability rules, and complete faan breakdown on every win.
• Bilingual Interface: Switch anytime between English and Traditional Chinese.
• Leagues, Achievements & Friends: Earn XP, maintain your daily streak, track regional leaderboards with real players, and connect with friends using your Ludi Player ID.

LUDI PRO SUBSCRIPTION
Upgrade to Ludi Pro for unlimited hearts, unlimited daily practice sessions, detailed progress insights, and exclusive mascot avatar frames.

• Ludi Pro Monthly: HK$48 / month (includes 7-day free trial)
• Ludi Pro Yearly: HK$368 / year (includes 7-day free trial)

Subscription payments are charged to your Apple ID account at confirmation of purchase (or after the free trial ends). Subscriptions automatically renew unless canceled at least 24 hours before the end of the current period. Manage or cancel your subscription anytime in your Apple ID Account Settings.

Privacy Policy: https://garyhcy.github.io/mahjong-learning/legal/privacy.html
Terms of Use: https://garyhcy.github.io/mahjong-learning/legal/terms.html
```

### What's New in 1.0.1（English）

```text
• Upgraded the single-player Practice Table with full Hong Kong Mahjong scoring rules, including concealed and added kongs, robbing a kong, 12-tile and Big Three Dragons bao liability, flower bouquets, and special limit hands.
• Cleaned up regional leaderboards to feature real players only.
• Improved Settings legal/support links and Pro subscription experience.
```

### App Review Notes（貼入 App Store Connect → App Review Information）

```text
Hello App Review Team,

1. Account Login (Required):
Ludi requires an account so learning progress, XP, streaks, and Pro entitlements stay synced across devices. Please sign in using the dedicated reviewer test account provided in the Sign-In Information fields above, or create a fresh account using Sign in with Apple, Google Sign-In, or Email/Password.

2. In-App Subscriptions (Ludi Pro):
Subscriptions (ludi_pro_monthly and ludi_pro_yearly, both with a 7-day free trial) are powered by RevenueCat and Apple StoreKit. You can access the paywall from Settings > Subscription > View Plans, or when hearts / daily practice sessions run out. "Restore Purchases", Terms of Use, and Privacy Policy links are clearly displayed on the paywall screen.

3. In-App Account Deletion:
Users can permanently delete their account and all associated cloud data anytime via Settings > Account Management > Delete Account.

4. Non-Gambling Educational App:
Ludi is strictly an educational Hong Kong Mahjong learning app. Practice table scores are purely instructional points with no real-money wagering, cash-out, or purchasable gambling chips.

Thank you!
Contact: ludi.gameandteach@gmail.com
```

---

## 2. Google Play Console 文案包（可直接貼上）

| 欄位 | 建議內容 | 字數檢查 |
| --- | --- | --- |
| **App Name** | `Ludi: Learn HK Mahjong` | 22 / 30 |
| **Short Description** | `Master Hong Kong Mahjong with bite-sized lessons, drills & a 4-player AI table.` | 79 / 80 |
| **Category** | Education | — |
| **Contact Email** | `ludi.gameandteach@gmail.com` | — |
| **Privacy Policy URL** | `https://garyhcy.github.io/mahjong-learning/legal/privacy.html` | — |
| **Account Deletion URL** | `https://garyhcy.github.io/mahjong-learning/legal/account-deletion.html` | — |

### Google Play Full Description

可直接使用上述 App Store Full Description，僅將最後一段改為 Google Play 訂閱條款：

```text
Subscription payments are charged to your Google Play account at confirmation of purchase (or after the free trial ends). Subscriptions automatically renew unless canceled at least 24 hours before the end of the current period. You can manage or cancel your subscription anytime in Google Play Subscriptions.
```

---

## 3. 隱私權與分級表填報清單（App Privacy + Play Data Safety + IARC）

| 資料類別 | 是否收集 | 用途 | 是否追蹤（ATT / IDFA） |
| --- | --- | --- | --- |
| Email Address / User ID（Firebase Auth） | 是 | 帳號登入、跨裝置學習進度同步 | 否 |
| Display Name / Region / Learning Progress（Firestore） | 是 | 個人檔案、排行榜與好友功能 | 否 |
| Purchase History（RevenueCat） | 是 | 驗證與恢復 Ludi Pro 訂閱權益 | 否 |
| Product Interaction / Diagnostics（Firebase Analytics） | 是 | 課程與練習體驗改善 | 否 |
| Financial / Location / Contacts / Photos | 否 | 不收集 | 否 |

- **IARC 分級關鍵填答**：被問及「是否包含模擬賭博（Simulated Gambling）」時，請注意 Ludi **不含籌碼購買、轉盤、押注或真錢兌換**，屬香港麻雀規則教學與計番訓練工具。

---

## 4. 商店截圖清單（6 張黃金架構）

建議統一使用 **iPhone 6.9"（1320 × 2868）** 與 **Android 手機（1080 × 1920）**，以英文 UI 拍攝，每張上方加淺綠品牌底色標題列：

| # | 截取畫面 | 英文主標（Headline） | 英文副標（Subheadline） |
| --- | --- | --- | --- |
| 1 | **Home 闖關地圖** (`HomeScreen`) | `Learn HK Mahjong in 5 Mins a Day` | `Structured stages from tiles to winning strategy` |
| 2 | **互動課程測驗** (`LearnScreen`) | `Interactive Tile & Faan Quizzes` | `Master real Hong Kong scoring rules step by step` |
| 3 | **單機四人實戰牌桌** (`TableScreen`) | `Play a Full 4-Player AI Table` | `Chow, pong, concealed kong, robbing kong & bao rules` |
| 4 | **食糊計番結算頁** (`TableScreen` Result) | `Instant Faan & Payout Breakdown` | `See every pattern, faan total, and half-discard payout` |
| 5 | **5 大專項訓練＋錯題本** (`PracticeScreen`) | `Sharpen Weak Spots Faster` | `Speed drills, sequence sorting & smart mistake review` |
| 6 | **聯賽、成就與好友** (`CommunityScreen`) | `Track Streaks & Climb Leagues` | `Earn XP, unlock badges, and compete with real players` |

> 本次同時已在瀏覽器 QA 產出實戰牌桌多場景截圖素材（見對話報告／QA 記錄），正式進 Figma/Canva 加上 6.9" 外框與上述主副標即可直接上傳。

---

## 5. 本輪已清除的拒審地雷 & 送審前最後 Checklist

### ✅ 已於本輪程式碼修正（Ready for Web Demo 驗收）

1. **移除假玩家與假聯賽排名**：`lib/services/leaderboard_merge.dart`、`lib/screens/community_screen.dart`、`lib/screens/community/all_leaderboard_page.dart` 已改為只顯示真實 Firestore 用戶（同步修復錯誤提示字串 `\${snapshot.error}`）。
2. **移除 `(Beta)` 版本字串**：`lib/screens/more_screen.dart` 已由 `1.0.0 (Beta)` 改為 `1.0.1`（避免觸發 Apple Guideline 2.2）。
3. **接通 Settings 4 個死按鈕**：`Terms of Service`、`Privacy Policy` 已接通線上法律頁 URL；`Help & Support`、`Send Feedback` 已接通含支援電郵（`ludi.gameandteach@gmail.com`）之聯絡與複製彈窗（避免 Apple Guideline 2.1）。
4. **Paywall 文案與 Pro 頭像框對齊 v1.0**：移除未開放之「線下約戰／約戰記錄」賣點（避免 Apple Guideline 3.1.2 / 2.3.1），並修正 `AvatarSelectionPage` 讓 Pro 會員可真實解鎖 Pro 頭像框。
5. **修復 Auth 註冊後非同步 `setState` 防護**：`lib/screens/auth_screen.dart` 加上 `mounted` 檢查。
6. **單機牌桌補齊完整港麻規則（對齊 `GARY_RULES_REFERENCE.md`＋兩條補充裁決）**：移除七對、修齊雙正花、一台花＝2 番不累加門風花、暗槓／加槓（暗槓不破門前清）、搶槓（一般搶加槓／十三么可搶暗槓＋被搶槓者包自摸全額）、十二章包／大三元包／包後不包先、槓上自摸／槓上槓自摸（補花重設）、海底撈月、花么、坎坎糊、九蓮寶燈（出銃須叫九扉）、天糊／地糊、大小花糊。

### ⏳ 驗收後正式送審前必須完成的 6 件事（需於 Console / 實機完成）

- [ ] **Android `targetSdk` 升至 36（重要）**：目前 `android/app/build.gradle.kts` 為 `compileSdk = 36`、`targetSdk = 35`。Google Play 2026 年 8 月起新上架與更新均強制要求 `targetSdk = 36`（Android 16），打包正式 AAB 前須先改為 `36` 並用本地 `android/key.properties` 簽名。
- [ ] **iOS `Info.plist` 審核小項**：建議補上 `ITSAppUsesNonExemptEncryption = false`（免每次 TestFlight 手動答出口加密問卷）；另留意目前宣告了 `UIBackgroundModes: remote-notification`，若 v1.0 尚未推播遠端通知，審核員若查問需確認或暫時移除該項。
- [ ] **建立審核專用測試帳號**：於 Firebase 建立一組專供 Apple / Google 審核員登入的 Email＋密碼帳號（不要用個人帳號），填入 App Store Connect & Play Console 審核資訊。
- [ ] **升級建置版號並重跑 Codemagic iOS + Android AAB**：確認 `pubspec.yaml` build number 高於 2026-07 已上傳版本（例：`1.0.1+4`），觸發 Codemagic `ios-workflow` 產出新 TestFlight build，並產出簽名 Android Release AAB。
- [ ] **實機回歸測試（4 個月跨版必測）**：於 iOS TestFlight 與 Android 內部測試實機驗證：① Sign in with Apple / Google / Email；② RevenueCat 沙盒購買 `ludi_pro_monthly` / `ludi_pro_yearly` ＋ Restore Purchases；③ 用免洗帳號走完一次 Account Deletion；④ Settings 法律連結與實戰牌桌一局完整流程。
- [ ] **收緊 `firestore.rules`**：移除 `firestore.rules` 第 9 行遺留的 `uid.matches('^fake_')` 寫入規則，並發佈至 Firebase 專案 `ludi-mahjong-46d78`。
