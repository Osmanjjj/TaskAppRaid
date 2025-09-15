# HabitRaid - ゲーミフィケーション習慣管理アプリ

## 概要
HabitRaidは、RPG要素を取り入れた習慣管理アプリです。習慣を達成することでキャラクターを成長させ、仲間と協力してレイドバトルに挑戦できます。

## 主な機能

### 🎮 ゲーム要素
- **キャラクター育成**: レベルアップ、ステータス成長
- **インベントリシステム**: アイテム収集と装備管理
- **ガチャシステム**: クリスタルを使用した報酬獲得
- **レイドバトル**: リアルタイム協力バトル
- **ギルドシステム**: 仲間との協力プレイ

### 📱 習慣管理
- **習慣トラッキング**: 日々の習慣を記録
- **ストリークシステム**: 連続達成ボーナス
- **リマインダー**: プッシュ通知による習慣実行の促進
- **統計分析**: 進捗の可視化

### 👥 ソーシャル機能
- **フレンドシステム**: フレンドコードで友達を追加
- **相互サポート**: 友達への応援機能
- **ランキング**: グローバル/フレンドランキング

## セットアップ

### 必要環境
- Flutter 3.0以上
- Dart 3.0以上
- iOS 14.0以上 / Android API 21以上

### インストール手順

1. リポジトリをクローン
```bash
git clone https://github.com/Osmanjjj/TaskAppRaid.git
cd TaskAppRaid
```

2. 環境変数の設定
```bash
cp .env.example .env
# .envファイルを編集して、必要な環境変数を設定
```

3. 依存関係のインストール
```bash
flutter pub get
```

4. iOS向けの設定（macOSのみ）
```bash
cd ios
pod install
cd ..
```

5. アプリの実行
```bash
flutter run
```

## 環境変数

`.env.example`を`.env`にコピーして、以下の環境変数を設定してください：

- `SUPABASE_URL`: SupabaseプロジェクトのURL
- `SUPABASE_ANON_KEY`: Supabaseの匿名キー
- `SUPABASE_ACCESS_TOKEN`: Supabaseアクセストークン

## データベース構造

### 主要テーブル
- `users` - ユーザー情報
- `habits` - 習慣
- `habit_logs` - 習慣完了記録
- `characters` - キャラクターマスター
- `user_characters` - ユーザー所持キャラクター
- `raid_battles` - レイドバトル
- `battle_participants` - バトル参加記録
- `crystal_inventory` - 結晶インベントリ
- `battle_points` - バトルポイント
- `gacha_pools` - ガチャプール
- `guilds` - ギルド
- `subscriptions` - サブスクリプション

### 主要RPC関数
- `initialize_user()` - 新規ユーザー初期化
- `complete_habit(user_id, habit_id)` - 習慣完了処理
- `attack_raid(user_id, raid_id, character_id, skill_type)` - レイド攻撃
- `perform_gacha(user_id, pool_id, count)` - ガチャ実行
- `get_user_info(user_id)` - ユーザー情報取得
- `get_current_raid()` - 現在のレイド情報取得

## 開発

### コマンド

```bash
# テストの実行
flutter test

# ビルド（iOS）
flutter build ios

# ビルド（Android）
flutter build apk
```

## セキュリティ

- 環境変数は`.env`ファイルで管理し、リポジトリには含めない
- APIキーや認証情報は絶対にコミットしない
- `.gitignore`で機密ファイルを除外
- 本番環境では適切なRLSポリシーを設定

## ライセンス

MIT License

## 貢献

プルリクエストを歓迎します。大きな変更の場合は、まずissueを開いて変更内容を議論してください。

## サポート

問題や質問がある場合は、GitHubのIssuesセクションで報告してください
