# Supabaseスニペット整理計画

## 現在のスニペット分類

### 🟢 残すべきスニペット（整理して保持）

1. **基本システム**
   - `Database Status Check` - データベース状態確認
   - `User Profiles` - ユーザープロファイル（既に動作中）
   - `Characters Table` - キャラクターテーブル（既に動作中）

2. **クリスタルシステム**
   - `Crystal Inventory System` - 最新版のみ保持

3. **ガチャシステム**（統合版を作成）
   - 最新の統合版SQLのみ保持
   - 古いバージョンは削除

### 🔴 削除すべきスニペット

1. **重複しているもの**
   - 複数の`Character Class Column`
   - 複数の`Character Level Experience`
   - 古いバージョンの関数

2. **エラーが出たもの**
   - 実行時にエラーが発生したスニペット
   - 依存関係が解決できないもの

3. **一時的なもの**
   - テスト用のスニペット
   - デバッグ用のクエリ

## 整理手順

### ステップ1: バックアップ
```sql
-- 重要なデータをバックアップ
-- characters, crystal_inventory などのデータをエクスポート
```

### ステップ2: 不要なスニペットを削除
Supabaseダッシュボードで：
1. SQL Editorを開く
2. 左側のスニペットリストで不要なものを選択
3. 右クリック → Delete または ゴミ箱アイコン

### ステップ3: 残すスニペットを整理
命名規則を統一：
```
01_Core_Tables
02_Crystal_System
03_Gacha_System_Complete
04_Helper_Functions
99_Utility_Queries
```

### ステップ4: 新しい統合スニペットを作成

#### 基本テーブル定義（01_Core_Tables）
- users関連
- characters関連
- 基本的なENUM型

#### クリスタルシステム（02_Crystal_System）
- crystal_inventory
- crystal関連の関数とトリガー

#### ガチャシステム（03_Gacha_System_Complete）
- items, gacha_pools, character_inventory
- perform_gacha関数
- 関連するヘルパー関数

#### ユーティリティ（99_Utility_Queries）
- データ確認用クエリ
- クリーンアップ用クエリ

## 推奨される新しい構成

```
Supabase Snippets/
├── 01_Core_Tables/
│   ├── users_and_profiles.sql
│   ├── characters_table.sql
│   └── basic_enums.sql
├── 02_Crystal_System/
│   └── crystal_complete.sql
├── 03_Gacha_System/
│   └── gacha_complete.sql
├── 04_Functions/
│   └── helper_functions.sql
└── 99_Utilities/
    ├── check_database_state.sql
    └── cleanup_queries.sql
```

## 注意事項

1. **実行前に必ずバックアップ**
2. **依存関係を考慮して削除**
3. **実行済みのものは記録を残す**
4. **チームで作業している場合は共有**