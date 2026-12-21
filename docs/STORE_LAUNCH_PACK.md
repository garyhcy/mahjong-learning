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
Upgrade to Ludi Pro for unlimited hearts, unlimited daily practice sessions, and exclusive mascot avatar frames.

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

### ✅ 已於本輪程式碼修正（含 10 項獨立對抗稽核 P0 全清）

1. **移除假玩家與假聯賽排名**：`lib/services/leaderboard_merge.dart`、`lib/screens/community_screen.dart`、`lib/screens/community/all_leaderboard_page.dart` 已改為只顯示真實 Firestore 用戶，並修正 `{n}` 佔位符與錯誤訊息。
2. **移除 `(Beta)` 字串與接通死按鈕**：`more_screen.dart` 版本改為 `1.0.1`、接通 Terms/Privacy/Support/Feedback；`practice_screen.dart` 每日上限「Upgrade to Pro」按鈕已正確開啟付費牆。
3. **Paywall 完整合規與 Pro 頭像持久化**：移除未實作的統計／約戰賣點，購買按鈕明確揭露訂閱週期（`/ month`、`/ year`）與 7 天試用條款；`AvatarSelectionPage` 已真正保存至本機與雲端並在社群頁即時顯示。
4. **Android 11–16 與 Play 2026 政策就緒**：`AndroidManifest.xml` 補上 `https`/`http`/`mailto` `<queries>`；`android/app/build.gradle.kts` 已升至 `targetSdk = 36` 並加上無 `key.properties` 保護。
5. **跨裝置雲端同步、好友與刪帳防護**：`GameState` 雲端同步補寫 `region`/`lessonCompleted`/`lessonBestAccuracy`/`avatarId` 並移除登入前匿名登入；`acceptFriendRequest` 與本地 `firestore.rules` 已修正為原子驗證並移除 `fake_*` 後門；刪帳失敗自動回滾雲端檔案，成功則清空本機 `SharedPreferences`。
6. **單機牌桌補齊完整港麻規則與搶食優先權**：500 局壓力測試驗證 0 搶食違規（食糊 > 槓 > 碰 > 上與截糊順位嚴格執行）、144 張牌守恆與全套港麻計番／包牌規則。

### ⏳ 驗收後正式送審前必須完成的 5 件事（需於 Console / 實機完成）

- [ ] **發佈更新後的 `firestore.rules`**：本地 `firestore.rules` 已修好好友接受原子權限並移除 `fake_*` 後門，請審閱後發佈至 Firebase 專案 `ludi-mahjong-46d78`（否則線上接受好友邀請仍會被舊規則擋住）。
- [ ] **Apple Sign-In Token Revocation（Guideline 5.1.1(v)）**：目前刪帳已清雲端與本機資料並刪 Firebase Auth 帳號；若需滿足 Apple 審查對 Sign in with Apple 撤銷 refresh token 的硬性要求，需以含 Apple Sign-In Private Key 的 Cloud Function 補接撤銷端點。
- [ ] **iOS `Info.plist` 審核小項**：建議補上 `ITSAppUsesNonExemptEncryption = false`，並確認 `UIBackgroundModes: remote-notification` 在 v1.0 無推播時是否先移除。
- [ ] **建立審核專用測試帳號並升版號**：建立專供審核員登入的 Email＋密碼帳號；`pubspec.yaml` 升版號（如 `1.0.1+4`）後觸發 Codemagic `ios-workflow` 與產出簽名 Android Release AAB。
- [ ] **實機回歸測試**：於 iOS TestFlight 與 Android 內部測試實機驗證 Apple/Google/Email 登入、RevenueCat 沙盒購買＋Restore、免洗帳號刪帳、接受好友邀請與 Settings 法律連結。
