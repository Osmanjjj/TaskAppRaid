# 習慣形成×RPGアプリ「HabitRaid」要件定義書

## 1. プロジェクト概要

### 1.1 プロジェクト名
**HabitRaid（ハビットレイド）**

### 1.2 コンセプト
習慣達成をRPG要素で楽しくする、協力型オンライン習慣形成アプリ

### 1.3 技術スタック
- **フロントエンド**: Flutter (Dart)
- **バックエンド**: Supabase
- **認証**: Supabase Auth
- **リアルタイム**: Supabase Realtime
- **ストレージ**: Supabase Storage
- **決済**: RevenueCat
- **分析**: Firebase Analytics

## 2. 機能要件

### 2.1 コア機能

#### 2.1.1 ユーザー管理
**認証:**
- メール/パスワード登録
- ソーシャルログイン（Google, Apple）
- ゲストログイン → 後から本登録

**プロフィール:**
- ユーザー名（一意）
- アバター画像
- 自己紹介文
- 習慣達成統計

#### 2.1.2 習慣管理システム
**習慣作成:**
- タイトル（最大30文字）
- カテゴリ選択（運動/学習/健康/仕事/趣味）
- 頻度設定（毎日/週X回/特定曜日）
- リマインダー時刻
- 難易度設定（獲得ポイントに影響）

**習慣追跡:**
- チェックイン機能
- 連続達成日数（ストリーク）
- カレンダービュー
- 進捗グラフ

#### 2.1.3 バトルポイントシステム
**ポイント獲得:**
- 基本ポイント: タスク完了時
- ボーナス: 連続達成（×1.5, ×2.0...）
- 難易度補正: Easy×0.8, Normal×1.0, Hard×1.5
- 時間ボーナス: 設定時刻±30分以内で×1.2

**ポイント用途:**
- レイドバトル参加
- スキル発動
- アイテム交換

### 2.2 ゲーム機能

#### 2.2.1 レイドバトルシステム
**開催時間:**
- 毎日20:00-22:00
- 週末特別レイド（土日13:00-15:00）

**バトル仕様:**
- 最大100人同時参加
- リアルタイムダメージ表示
- 貢献度ランキング
- 制限時間30分

**報酬:**
- 参加報酬: 結晶×5
- ダメージ報酬: 貢献度に応じて
- MVP報酬: 上位3名に限定アイテム

#### 2.2.2 習慣の結晶システム
**結晶種類:**
- 青結晶: 単発タスク（1個）
- 緑結晶: 7日連続（5個）
- 金結晶: 30日連続（20個）
- 虹結晶: 仲間支援（3個）

**ガチャ:**
- 単発: 結晶×5
- 10連: 結晶×45（10%お得）
- レアリティ: N(60%), R(30%), SR(8%), SSR(2%)

#### 2.2.3 キャラクターシステム
**キャラクター:**
- 初期キャラ5種から選択
- ガチャで追加キャラ獲得
- レベルアップ（習慣達成で経験値）
- スキル3種（攻撃/防御/サポート）

**育成:**
- レベル上限: 100
- 進化: レベル50で可能
- スキル強化: 同キャラ合成

#### 2.2.4 ギルドシステム
**ギルド機能:**
- 作成: プレミアム会員のみ
- 参加: 無料（最大3ギルド）
- 定員: 30名
- ギルドチャット
- ギルドクエスト

**ギルドクエスト:**
- 週次目標設定
- 全員の達成率で報酬
- ランキングシステム

### 2.3 ソーシャル機能

#### 2.3.1 フレンドシステム
- QRコード/ID検索
- 相互フォロー
- 習慣の共有
- 応援機能（+虹結晶）

#### 2.3.2 ランキング
- 週間達成率
- 月間獲得ポイント
- レイドダメージ
- ギルドランキング

### 2.4 マネタイズ機能

#### 2.4.1 課金プラン

**基本プレミアム（月額500円）:**
- 広告非表示
- 結晶変換率1.5倍
- 詳細統計機能
- 習慣数無制限

**ギルドプレミアム（月額300円）:**
- ギルド作成権
- カスタムクエスト
- 専用チャットスタンプ

**バトルパス（月額800円）:**
- 限定キャラ確定
- 特別スキル
- イベント優先参加

## 3. 非機能要件

### 3.1 パフォーマンス
- 起動時間: 3秒以内
- API応答: 1秒以内
- レイドバトル遅延: 100ms以内
- 同時接続: 1000人対応

### 3.2 セキュリティ
- 通信: HTTPS必須
- 認証: JWT使用
- データ: 暗号化保存
- 決済: RevenueCat経由

### 3.3 可用性
- 稼働率: 99.5%以上
- バックアップ: 日次
- 障害復旧: 4時間以内

## 4. データベース設計

### 4.1 主要テーブル

```sql
-- ユーザー
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  email TEXT UNIQUE NOT NULL,
  username TEXT UNIQUE NOT NULL,
  avatar_url TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

-- 習慣
CREATE TABLE habits (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id),
  title TEXT NOT NULL,
  category TEXT NOT NULL,
  frequency JSONB NOT NULL,
  difficulty TEXT DEFAULT 'normal',
  reminder_time TIME,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP DEFAULT NOW()
);

-- 習慣記録
CREATE TABLE habit_logs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  habit_id UUID REFERENCES habits(id),
  user_id UUID REFERENCES users(id),
  completed_at TIMESTAMP DEFAULT NOW(),
  points INTEGER NOT NULL,
  streak_count INTEGER DEFAULT 1
);

-- キャラクター
CREATE TABLE characters (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  rarity TEXT NOT NULL,
  base_stats JSONB NOT NULL,
  skills JSONB NOT NULL
);

-- ユーザー所持キャラ
CREATE TABLE user_characters (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id),
  character_id UUID REFERENCES characters(id),
  level INTEGER DEFAULT 1,
  experience INTEGER DEFAULT 0,
  is_active BOOLEAN DEFAULT false
);

-- レイドバトル
CREATE TABLE raid_battles (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  boss_name TEXT NOT NULL,
  total_hp INTEGER NOT NULL,
  current_hp INTEGER NOT NULL,
  start_time TIMESTAMP NOT NULL,
  end_time TIMESTAMP NOT NULL,
  status TEXT DEFAULT 'active'
);

-- バトル参加記録
CREATE TABLE battle_participants (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  raid_id UUID REFERENCES raid_battles(id),
  user_id UUID REFERENCES users(id),
  damage_dealt INTEGER DEFAULT 0,
  rewards JSONB
);
```

### 4.2 Supabase RLS（Row Level Security）

```sql
-- ユーザーは自分のデータのみアクセス可能
ALTER TABLE habits ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage own habits" ON habits
  FOR ALL USING (auth.uid() = user_id);

-- レイドバトルは全員閲覧可能
CREATE POLICY "Everyone can view raids" ON raid_battles
  FOR SELECT USING (true);
```

## 5. 画面設計

### 5.1 主要画面
1. スプラッシュ画面
2. 認証画面（ログイン/登録）
3. ホーム画面（今日のタスク）
4. 習慣管理画面（追加/編集/削除）
5. バトル画面（レイド参加）
6. ガチャ画面
7. キャラクター画面（一覧/詳細/育成）
8. ギルド画面（チャット/クエスト）
9. ランキング画面
10. 設定画面（課金/プロフィール）

### 5.2 画面遷移図
```
スプラッシュ → 認証済み？
  ├─ No → ログイン画面
  └─ Yes → ホーム画面
            ├─ 習慣管理
            ├─ バトル
            ├─ ガチャ
            ├─ キャラクター
            ├─ ギルド
            ├─ ランキング
            └─ 設定
```

## 6. API設計

### 6.1 主要エンドポイント

**認証:**
- POST /auth/signup
- POST /auth/login
- POST /auth/logout

**習慣:**
- GET /habits
- POST /habits
- PUT /habits/:id
- DELETE /habits/:id
- POST /habits/:id/complete

**バトル:**
- GET /raids/current
- POST /raids/:id/attack
- GET /raids/:id/ranking

**ガチャ:**
- POST /gacha/single
- POST /gacha/multi

## 7. 開発スケジュール

### Phase 1: MVP開発（3ヶ月）
- **1ヶ月目**: 基本機能（認証、習慣管理）
- **2ヶ月目**: ゲーム要素（ポイント、キャラ）
- **3ヶ月目**: レイドバトル、テスト

### Phase 2: 拡張機能（2ヶ月）
- **4ヶ月目**: ギルド、ソーシャル機能
- **5ヶ月目**: 課金実装、最適化

### Phase 3: 運用改善（継続）
- A/Bテスト
- パフォーマンス改善
- 新機能追加

## 8. リスクと対策

### 8.1 技術的リスク
- **リアルタイム同期**: Supabase Realtimeの制限
- **対策**: 必要に応じてWebSocket追加

### 8.2 ビジネスリスク
- **低継続率**: ゲーム要素が逆効果
- **対策**: A/Bテストで検証

### 8.3 運用リスク
- **サーバー負荷**: レイド時のスパイク
- **対策**: オートスケーリング設定

## 9. 成功指標（KPI）

### 技術指標
- クラッシュ率: 0.1%以下
- 応答時間: 95%が1秒以内

### ビジネス指標
- DAU/MAU: 30%以上
- 7日継続率: 40%以上
- 課金率: 8%以上
- ARPU: 500円以上

---

## 実装状況（2025年8月13日時点）

### ✅ 実装済み機能

#### コア機能
- [x] **ユーザー認証**（Supabase Auth）
  - メール/パスワード認証
  - セッション管理
- [x] **ユーザープロフィール**
  - ユーザー名表示
  - レベル/経験値システム
  - ポイント管理
- [x] **習慣管理システム**
  - 習慣の作成/削除
  - 難易度設定（Easy/Normal/Hard）
  - アクティブ/非アクティブ切り替え
  - 習慣完了機能
  - 今日の完了状態管理
- [x] **ポイントシステム**
  - 難易度に応じたポイント獲得
  - レベルアップ機能（経験値増加型）
  - ポイント永続化

#### ゲーム機能
- [x] **結晶システム**
  - 青/緑/金/虹結晶の管理
  - タスク完了時の結晶獲得
- [x] **キャラクター表示**
  - ピクセルアートキャラクター
  - レベルに応じた見た目変化
  - アニメーション機能
- [x] **ガチャシステム**（基本実装）
  - ガチャ画面
  - 基本的なガチャ機能
- [x] **バトル画面**（UI のみ）
- [x] **ギルド画面**（UI のみ）

#### UI/UX
- [x] **ホーム画面**
  - ステータスカード
  - キャラクター表示
  - 今日の習慣リスト
  - クイックアクション
- [x] **習慣管理画面**
  - 習慣リスト表示
  - 統計情報表示
  - 完了状態の同期
- [x] **ナビゲーション**
  - ボトムナビゲーション
  - 画面遷移

### ❌ 未実装機能

#### コア機能
- [ ] ソーシャルログイン（Google, Apple）
- [ ] ゲストログイン
- [ ] アバター画像アップロード
- [ ] 自己紹介文
- [ ] 習慣カテゴリ機能
- [ ] 頻度設定（週X回/特定曜日）
- [ ] リマインダー通知
- [ ] カレンダービュー
- [ ] 進捗グラフ
- [ ] ストリークボーナス
- [ ] 時間ボーナス

#### ゲーム機能
- [ ] レイドバトルシステム（全体）
- [ ] リアルタイム同期
- [ ] ガチャ演出
- [ ] キャラクター育成システム
- [ ] スキルシステム
- [ ] ギルド機能（実装）
- [ ] ギルドクエスト

#### ソーシャル機能
- [ ] フレンドシステム
- [ ] QRコード招待
- [ ] 習慣共有
- [ ] 応援機能
- [ ] ランキングシステム

#### マネタイズ
- [ ] RevenueCat統合
- [ ] プレミアムプラン
- [ ] バトルパス
- [ ] 広告表示

#### その他
- [ ] Firebase Analytics
- [ ] プッシュ通知
- [ ] オフライン対応
- [ ] 多言語対応

### 📊 進捗率
- **コア機能**: 約40%
- **ゲーム機能**: 約25%
- **ソーシャル機能**: 0%
- **マネタイズ**: 0%
- **全体進捗**: 約30%

### 🎯 次の実装優先事項
1. ストリークシステムの実装
2. レイドバトルの基本実装
3. ガチャ演出の改善
4. フレンドシステムの基本実装
5. プッシュ通知の実装