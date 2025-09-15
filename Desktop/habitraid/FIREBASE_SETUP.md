# Firebase セットアップガイド

## 1. Firebaseプロジェクトの作成

1. [Firebase Console](https://console.firebase.google.com/)にアクセス
2. 「プロジェクトを作成」をクリック
3. プロジェクト名: `HabitRaid` を入力
4. Google Analyticsを有効化（チェックを入れる）
5. Analyticsの地域を選択（日本）
6. プロジェクトを作成

## 2. iOS設定

### 2.1 アプリの追加
1. Firebaseコンソール → プロジェクト設定 → 「アプリを追加」
2. iOSアイコンを選択
3. iOSバンドルID: `com.yourcompany.habitraid`
4. アプリのニックネーム: `HabitRaid iOS`
5. App Store ID: （オプション、後で追加可能）

### 2.2 設定ファイルのダウンロード
1. `GoogleService-Info.plist` をダウンロード
2. Xcodeでプロジェクトを開く
3. Runner → Runner フォルダに `GoogleService-Info.plist` をドラッグ＆ドロップ
4. 「Copy items if needed」にチェック
5. Target: Runner を選択

### 2.3 Xcodeでの設定
```bash
cd ios
pod install
```

## 3. Android設定

### 3.1 アプリの追加
1. Firebaseコンソール → プロジェクト設定 → 「アプリを追加」
2. Androidアイコンを選択
3. Androidパッケージ名: `com.yourcompany.habitraid`
4. アプリのニックネーム: `HabitRaid Android`
5. デバッグ用署名証明書（SHA-1）を追加（オプション、後で追加可能）

### 3.2 設定ファイルのダウンロード
1. `google-services.json` をダウンロード
2. `android/app/` フォルダに配置

### 3.3 Gradleファイルの更新

#### android/build.gradle
```gradle
buildscript {
    dependencies {
        // 既存の依存関係に追加
        classpath 'com.google.gms:google-services:4.4.0'
    }
}
```

#### android/app/build.gradle
```gradle
apply plugin: 'com.android.application'
apply plugin: 'com.google.gms.google-services'  // この行を追加

android {
    defaultConfig {
        minSdkVersion 21  // 21以上に設定
    }
}
```

## 4. FlutterFireの設定

### 4.1 FlutterFire CLIのインストール
```bash
dart pub global activate flutterfire_cli
```

### 4.2 設定の実行
```bash
flutterfire configure
```

選択項目:
- プロジェクト: HabitRaid
- プラットフォーム: iOS, Android
- Bundle ID/Package Name: 自動検出されるはず

## 5. Firebase Analyticsの設定

### 5.1 コンソールでの設定
1. Firebase Console → Analytics → ダッシュボード
2. 「イベント」タブでカスタムイベントを確認
3. 「ユーザープロパティ」でユーザー属性を設定

### 5.2 カスタムイベントの定義
Firebase Console → Analytics → イベント → カスタム定義を作成

推奨カスタムイベント:
- `habit_completed` - 習慣完了
- `streak_achievement` - ストリーク達成
- `raid_participation` - レイド参加
- `gacha_pull` - ガチャ実行
- `guild_join` - ギルド参加

### 5.3 コンバージョンイベントの設定
重要なイベントをコンバージョンとして設定:
- `subscription_start` - サブスクリプション開始
- `first_habit_completed` - 初回習慣完了
- `tutorial_complete` - チュートリアル完了

## 6. デバッグモード

### iOS
Xcodeで実行時の引数を追加:
1. Product → Scheme → Edit Scheme
2. Run → Arguments → Arguments Passed on Launch
3. `-FIRAnalyticsDebugEnabled` を追加

### Android
```bash
adb shell setprop debug.firebase.analytics.app com.yourcompany.habitraid
```

デバッグモードを解除:
```bash
adb shell setprop debug.firebase.analytics.app .none.
```

## 7. プライバシー設定

### iOS - Info.plist
```xml
<key>NSUserTrackingUsageDescription</key>
<string>このアプリは、より良いサービスを提供するために分析データを収集します。</string>
```

### Android - AndroidManifest.xml
```xml
<meta-data
    android:name="google_analytics_adid_collection_enabled"
    android:value="false" />
<meta-data
    android:name="google_analytics_default_allow_ad_personalization_signals"
    android:value="false" />
```

## 8. 環境別設定

### 開発環境と本番環境の分離
1. Firebaseプロジェクトを環境ごとに作成
   - `habitraid-dev` - 開発環境
   - `habitraid-prod` - 本番環境

2. 設定ファイルを環境ごとに管理
   - iOS: `GoogleService-Info-dev.plist`, `GoogleService-Info-prod.plist`
   - Android: `google-services-dev.json`, `google-services-prod.json`

3. ビルド設定で切り替え

## 9. テスト

### リアルタイムでイベントを確認
1. Firebase Console → Analytics → DebugView
2. デバッグモードのデバイスでアプリを実行
3. イベントがリアルタイムで表示される

### 24時間後の確認
通常のイベントは24時間後にAnalyticsダッシュボードに反映

## 10. トラブルシューティング

### イベントが表示されない
- デバッグモードが有効か確認
- ネットワーク接続を確認
- 設定ファイルが正しく配置されているか確認

### ビルドエラー
- `flutter clean` を実行
- `flutter pub get` を実行
- iOS: `cd ios && pod install`
- Android: Gradleの同期を実行

### Analytics無効化（ユーザー設定）
```dart
// アプリ内でユーザーが無効化できるように
await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(false);
```

## 11. コンプライアンス

### GDPR対応
- プライバシーポリシーにAnalyticsの使用を明記
- オプトアウト機能を提供

### COPPA対応（13歳未満）
```dart
await FirebaseAnalytics.instance.setConsent({
  ConsentType.analyticsStorage: ConsentStatus.denied,
  ConsentType.adStorage: ConsentStatus.denied,
});
```

## 12. 本番リリース前チェックリスト

- [ ] デバッグモードが無効になっている
- [ ] プライバシーポリシーが更新されている
- [ ] 必要なイベントが定義されている
- [ ] コンバージョンイベントが設定されている
- [ ] ユーザープロパティが設定されている
- [ ] クラッシュレポート（Crashlytics）が有効（オプション）