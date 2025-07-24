# ガチャシステムセットアップガイド

## 現在の問題点

1. **データベースとアプリケーションの不整合**
   - Flutterモデルのプロパティ名とデータベースのカラム名が一致していない
   - 必要なテーブルや関数が存在しない

2. **マイグレーションの混乱**
   - 複数のバージョンのマイグレーションファイルが存在
   - どれが実行済みか不明

## 推奨される解決方法

### オプション1: 完全リセット（推奨）

1. **現在の状態を確認**
```sql
-- 00_check_current_state.sql を実行
```

2. **ガチャ関連のテーブルを全て削除**
```sql
DROP TABLE IF EXISTS gacha_history CASCADE;
DROP TABLE IF EXISTS gacha_pool_items CASCADE;
DROP TABLE IF EXISTS character_inventory CASCADE;
DROP TABLE IF EXISTS gacha_pools CASCADE;
DROP TABLE IF EXISTS items CASCADE;
```

3. **シンプルなガチャシステムを構築**
   - 最小限の機能から始める
   - 動作確認してから機能を追加

### オプション2: 既存のシステムを修正

1. **カラム名の統一**
   - Flutter側のモデルをデータベースに合わせる
   - または、データベースをFlutter側に合わせる

2. **エラーログを基に修正**
   - エラーメッセージに従って一つずつ修正

## 学習リソース

### PostgreSQL基礎
- [PostgreSQL公式ドキュメント](https://www.postgresql.org/docs/)
- 特に重要なトピック：
  - データ型（ENUM、UUID、JSONB）
  - 外部キー制約
  - ストアドファンクション
  - トリガー

### Supabase特有の機能
- [Supabase公式ドキュメント](https://supabase.com/docs)
- Row Level Security (RLS)
- Realtime機能
- Edge Functions

### Flutter + Supabase
- [supabase_flutter パッケージ](https://pub.dev/packages/supabase_flutter)
- 型安全なクエリの書き方
- エラーハンドリング

## シンプルな実装例

```sql
-- 最小限のガチャシステム
CREATE TABLE simple_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  rarity TEXT NOT NULL CHECK (rarity IN ('common', 'rare', 'epic', 'legendary'))
);

CREATE TABLE simple_inventory (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL,
  item_id UUID NOT NULL REFERENCES simple_items(id),
  created_at TIMESTAMP DEFAULT NOW()
);
```

```dart
// シンプルなFlutterモデル
class SimpleItem {
  final String id;
  final String name;
  final String rarity;

  SimpleItem.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      name = json['name'],
      rarity = json['rarity'];
}
```

## 今後の進め方

1. **小さく始める**
   - 基本的なCRUD操作から
   - 動作確認してから次へ

2. **エラーログを読む**
   - PostgreSQLのエラーコードを理解
   - Supabaseのレスポンス構造を理解

3. **型の一致を保つ**
   - データベースとアプリケーションの型定義を一致させる
   - 命名規則を統一する

4. **バージョン管理**
   - マイグレーションファイルに日付とバージョンを含める
   - 実行済みマイグレーションを記録する