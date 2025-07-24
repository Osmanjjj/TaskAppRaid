# Supabaseで整理されたスニペットを作成する手順

## ステップ1: Supabaseダッシュボードを開く

1. [Supabase Dashboard](https://app.supabase.com) にログイン
2. プロジェクトを選択
3. 左側メニューから「SQL Editor」をクリック

## ステップ2: 新しいスニペットを作成

### 00_Database_Check
1. 「+ New snippet」をクリック
2. 名前: `00_Database_Check`
3. 内容をコピー＆ペースト：

```sql
-- 現在のデータベース状態を確認
SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'public' 
ORDER BY table_name;

-- ENUM型を確認
SELECT typname 
FROM pg_type 
WHERE typtype = 'e' 
AND typnamespace = (SELECT oid FROM pg_namespace WHERE nspname = 'public');

-- 関数を確認
SELECT proname 
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public';
```

### 01_Core_Tables
1. 「+ New snippet」をクリック
2. 名前: `01_Core_Tables`
3. 既存のcharactersテーブル定義などをコピー

### 02_Crystal_System
1. 「+ New snippet」をクリック
2. 名前: `02_Crystal_System`
3. crystal_inventory関連のSQLをコピー

### 03_Gacha_Complete
1. 「+ New snippet」をクリック
2. 名前: `03_Gacha_Complete`
3. `/supabase/migrations/00_complete_gacha_system.sql`の内容をコピー

### 99_Utilities
1. 「+ New snippet」をクリック
2. 名前: `99_Utilities`
3. よく使うクエリを追加：

```sql
-- テーブルサイズ確認
SELECT 
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;

-- 最近追加されたデータ確認
SELECT * FROM characters ORDER BY created_at DESC LIMIT 10;
SELECT * FROM character_inventory ORDER BY acquired_at DESC LIMIT 10;
```

## ステップ3: 古いスニペットを削除

1. 不要なスニペットを選択
2. 右クリック → "Delete Snippet"
3. または上部のゴミ箱アイコンをクリック

## 完了チェックリスト

- [ ] 00_Database_Check 作成
- [ ] 01_Core_Tables 作成
- [ ] 02_Crystal_System 作成
- [ ] 03_Gacha_Complete 作成
- [ ] 99_Utilities 作成
- [ ] 古い重複スニペット削除
- [ ] エラーが出たスニペット削除