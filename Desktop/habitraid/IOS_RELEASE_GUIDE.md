# iOS リリース設定ガイド

## 🔐 アプリ署名設定

### 1. Bundle Identifier設定

**Xcodeで設定:**
1. `Runner.xcworkspace`を開く
2. 左側のナビゲーターで`Runner`プロジェクトを選択
3. `TARGETS` > `Runner`を選択
4. `General`タブで設定:
   - **Bundle Identifier**: `com.habitraid.app`
   - **Version**: `1.0.0`
   - **Build**: `1`

### 2. Signing & Capabilities

**Team設定:**
1. `Signing & Capabilities`タブを開く
2. `Automatically manage signing`にチェック
3. `Team`でApple Developer アカウントを選択
4. 各Configuration（Debug/Release）で同じ設定

### 3. Deployment Info

**対応デバイス設定:**
- **iOS Deployment Target**: 14.0
- **Device**: iPhone, iPad
- **Device Orientation**: 
  - Portrait ✅
  - Landscape Left ✅ 
  - Landscape Right ✅

## 📦 リリースビルド作成

### コマンドラインでのビルド

```bash
# 1. クリーンビルド
flutter clean
rm -rf ios/Pods ios/Podfile.lock
flutter pub get

# 2. iOS依存関係インストール
cd ios
pod install
cd ..

# 3. リリースビルド
flutter build ios --release --no-codesign
```

### Xcodeでのアーカイブ作成

1. **Xcodeでプロジェクトを開く**
```bash
open ios/Runner.xcworkspace
```

2. **ビルド設定確認**
   - Scheme: `Runner`
   - Device: `Any iOS Device (arm64)`

3. **アーカイブ作成**
   - メニューバー: `Product` > `Archive`
   - ビルド完了まで待機（5-10分）

4. **Organizerウィンドウ**
   - アーカイブ完了後、自動的に開く
   - 作成されたアーカイブを選択

## 📤 App Store Connectへのアップロード

### 1. Distribute App

Organizerウィンドウで:
1. `Distribute App`ボタンをクリック
2. `App Store Connect`を選択 > `Next`
3. `Upload`を選択 > `Next`
4. オプション選択:
   - ✅ Include bitcode for iOS content
   - ✅ Upload your app's symbols
5. `Next` > `Upload`

### 2. アップロード確認

```bash
# アップロード状態確認（ターミナル）
xcrun altool --list-apps \
  -u YOUR_APPLE_ID \
  -p YOUR_APP_SPECIFIC_PASSWORD
```

## 🧪 TestFlight設定

### 1. App Store Connectでの設定

1. [App Store Connect](https://appstoreconnect.apple.com)にログイン
2. `マイApp` > `HabitRaid`を選択
3. `TestFlight`タブを選択

### 2. テスター管理

**内部テスター（最大100人）:**
```
- 開発チーム
- QAチーム
- 信頼できる初期ユーザー
```

**外部テスター（最大10,000人）:**
```
- ベータテスター
- インフルエンサー
- 早期アクセス希望者
```

### 3. テストノート

```markdown
# HabitRaid ベータ版へようこそ！

## 新機能
- レイドバトルシステム
- ギルドクエスト
- AIコーチング

## テストポイント
1. 習慣の作成と完了
2. レイドバトルへの参加
3. ガチャシステム
4. 課金フロー（テスト環境）

## フィードバック
バグや改善案は以下までお願いします：
beta@habitraid.com
```

## 🚀 本番リリース

### 1. メタデータ準備

**App Store Connect > App情報:**
- プライマリ言語: 日本語
- カテゴリ: ヘルスケア/フィットネス
- サブカテゴリ: ゲーム

### 2. バージョン詳細

**リリースノート:**
```
バージョン 1.0.0

HabitRaid - 習慣をゲーム化する革新的なアプリが登場！

【主な機能】
• 習慣達成でキャラクター育成
• 最大100人でのレイドバトル
• ギルドシステムで仲間と協力
• AIコーチによる習慣化サポート
• Apple Health連携

【初回リリース特典】
• 限定キャラクター「創始者の騎士」
• 虹結晶10個プレゼント

一緒に習慣化の冒険を始めましょう！
```

### 3. レビュー用情報

**デモアカウント:**
```
メール: demo@habitraid.com
パスワード: DemoUser2025!
```

**レビューノート:**
```
このアプリは習慣管理とゲーミフィケーションを
組み合わせた新しいタイプのアプリです。

レイドバトルは毎日20:00-22:00に開催されます。
テスト用にいつでも参加できるデモレイドも用意しています。

課金機能はSandbox環境でテスト可能です。
```

## 📱 デバイス別対応

### iPhone対応
- iPhone 12以降推奨
- iOS 14.0以上必須

### iPad対応
- Split View対応
- Slide Over対応
- キーボードショートカット対応

## 🔧 トラブルシューティング

### よくあるエラーと対処法

**1. Code signing エラー**
```bash
# 証明書リセット
rm -rf ~/Library/MobileDevice/Provisioning\ Profiles/
# Xcodeで再度Automatically manage signingを設定
```

**2. アップロードエラー**
```bash
# ネットワーク設定確認
networksetup -setdnsservers Wi-Fi 8.8.8.8 8.8.4.4
```

**3. ビルドエラー**
```bash
# 完全クリーンビルド
rm -rf ~/Library/Developer/Xcode/DerivedData
flutter clean
flutter pub cache clean
flutter pub get
```

## 📋 最終チェックリスト

### リリース前確認
- [ ] Bundle ID正しい
- [ ] バージョン番号更新
- [ ] アイコン設定（1024x1024）
- [ ] LaunchScreen設定
- [ ] Info.plist権限設定
- [ ] 本番API URL設定
- [ ] デバッグコード削除
- [ ] クラッシュ分析有効化

### App Store提出前
- [ ] スクリーンショット全サイズ
- [ ] プライバシーポリシーURL
- [ ] サポートURL
- [ ] マーケティングURL
- [ ] 年齢制限設定
- [ ] 輸出コンプライアンス

---

*作成日: 2025年9月23日*
*対応Xcode: 16.4以降*
*Flutter: 3.8.1以降*