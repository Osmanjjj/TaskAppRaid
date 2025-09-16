# HabitRaid - ゲーミフィケーション習慣管理アプリ

## 概要
HabitRaidは、習慣形成をRPGゲームの要素と組み合わせた革新的なモバイルアプリケーションです。ユーザーは日々の習慣を完了することで経験値を獲得し、キャラクターを成長させながら楽しく習慣を身につけることができます。

## 主な機能

### ✅ 実装済み機能

#### 1. 基本機能
- **ユーザー認証**: Supabase Authを使用したセキュアな認証システム
- **習慣管理**: 習慣の作成、編集、削除、完了機能
- **キャラクターシステム**: レベルアップと経験値システム

#### 2. ゲーミフィケーション機能
- **ガチャシステム**: クリスタルを使用したアイテム獲得
- **インベントリ管理**: 獲得したアイテムの管理と装備
- **レイドバトル**: フレンドと協力してボスを倒す
- **ストリークシステム**: 連続達成日数の追跡

#### 3. ソーシャル機能
- **フレンドシステム**: フレンドコードによる友達追加
- **フレンドサポート**: 友達への応援機能
- **ギルドシステム**: プレイヤー同士のコミュニティ

#### 4. その他の機能
- **実績システム**: 様々な達成条件によるバッジ獲得
- **スタミナシステム**: 時間経過による回復
- **イベントシステム**: 期間限定イベントのサポート
- **サブスクリプション**: プレミアム機能へのアクセス

### 🔧 技術的な実装
- **パフォーマンス最適化**: デバウンス、スロットル、キャッシュ機能
- **エラーハンドリング**: 包括的なエラー処理システム
- **テーマシステム**: Material Design 3準拠のモダンUI
- **テストコード**: ユニットテスト、ウィジェットテスト、統合テスト

## 技術スタック

- **フロントエンド**: Flutter 3.32.5
- **バックエンド**: Supabase (PostgreSQL, Auth, Realtime)
- **状態管理**: Provider
- **UI/UX**: Material Design 3, Flutter Animate
- **その他**: 
  - RevenueCat (課金システム)
  - Flutter Local Notifications (通知)
  - Google Fonts (フォント)

## セットアップ方法

### 必要な環境
- Flutter SDK 3.32.5以上
- Dart SDK 3.8.1以上
- Xcode (iOS開発用)
- Android Studio (Android開発用)
- Supabase アカウント

### インストール手順

1. リポジトリをクローン
```bash
git clone https://github.com/Osmanjjj/TaskAppRaid.git
cd habitraid
```

2. 依存関係をインストール
```bash
flutter pub get
```

3. 環境変数を設定
`.env`ファイルを作成し、以下の内容を追加:
```env
SUPABASE_URL=your_supabase_url
SUPABASE_ANON_KEY=your_supabase_anon_key
REVENUECAT_API_KEY_IOS=your_revenuecat_ios_key
REVENUECAT_API_KEY_ANDROID=your_revenuecat_android_key
```

4. iOS向けの設定 (Mac必須)
```bash
cd ios
pod install
cd ..
```

5. アプリを実行
```bash
flutter run
```

## データベーススキーマ

主要なテーブル:
- `users`: ユーザー情報
- `characters`: キャラクター情報
- `habits`: 習慣データ
- `habit_logs`: 習慣完了履歴
- `inventory_items`: インベントリアイテム
- `achievements`: 実績情報
- `friendships`: フレンド関係
- `raid_battles`: レイドバトル情報
- `guilds`: ギルド情報

## テスト

テストの実行:
```bash
# すべてのテストを実行
flutter test

# 特定のテストを実行
flutter test test/models/habit_test.dart
```

## 今後の開発予定

- [ ] プッシュ通知の完全実装
- [ ] オフラインモード対応
- [ ] 多言語対応
- [ ] ダークモードの改善
- [ ] アニメーション効果の追加
- [ ] パフォーマンスの更なる最適化

## 貢献

プルリクエストは歓迎します。大きな変更の場合は、まずissueを開いて変更内容を議論してください。

## ライセンス

このプロジェクトは非公開プロジェクトです。無断での使用・複製を禁止します。

## お問い合わせ

質問や提案がある場合は、GitHubのissueを作成してください。

---

**開発者**: HabitRaid Development Team  
**最終更新**: 2025年1月