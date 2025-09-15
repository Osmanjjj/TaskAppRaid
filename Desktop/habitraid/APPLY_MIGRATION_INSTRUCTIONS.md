# weekly_rankings RLSエラー修正方法

## 問題
タスク完了時に「new row violates row-level security policy for table "weekly_rankings"」エラーが発生

## 解決方法

### 方法1: Supabaseダッシュボードから直接実行（推奨）

1. 以下のURLにアクセス:
   https://supabase.com/dashboard/project/balvsjizjdqemriufqog/sql/new

2. 以下のSQLをコピーして貼り付け:

```sql
-- Fix weekly_rankings RLS policies to prevent errors on habit completion

-- Drop existing restrictive policies
DROP POLICY IF EXISTS "System can update weekly rankings" ON weekly_rankings;
DROP POLICY IF EXISTS "System can update monthly rankings" ON monthly_rankings;

-- Update the weekly ranking function with SECURITY DEFINER
CREATE OR REPLACE FUNCTION update_weekly_ranking()
RETURNS void 
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  week_start_date DATE := date_trunc('week', CURRENT_DATE);
  week_end_date DATE := week_start_date + INTERVAL '6 days';
BEGIN
  INSERT INTO weekly_rankings (user_id, week_start, week_end, points_earned, habits_completed)
  SELECT 
    hl.user_id,
    week_start_date,
    week_end_date,
    COALESCE(SUM(hl.points), 0),
    COUNT(*)
  FROM habit_logs hl
  WHERE hl.completed_at >= week_start_date
    AND hl.completed_at <= week_end_date + INTERVAL '23 hours 59 minutes 59 seconds'
  GROUP BY hl.user_id
  ON CONFLICT (user_id, week_start) 
  DO UPDATE SET
    points_earned = EXCLUDED.points_earned,
    habits_completed = EXCLUDED.habits_completed,
    updated_at = NOW();
END;
$$ LANGUAGE plpgsql;

-- Update the monthly ranking function with SECURITY DEFINER
CREATE OR REPLACE FUNCTION update_monthly_ranking()
RETURNS void 
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  month_start_date DATE := date_trunc('month', CURRENT_DATE);
  month_end_date DATE := month_start_date + INTERVAL '1 month' - INTERVAL '1 day';
BEGIN
  INSERT INTO monthly_rankings (user_id, month_start, month_end, points_earned, habits_completed)
  SELECT 
    hl.user_id,
    month_start_date,
    month_end_date,
    COALESCE(SUM(hl.points), 0),
    COUNT(*)
  FROM habit_logs hl
  WHERE hl.completed_at >= month_start_date
    AND hl.completed_at <= month_end_date + INTERVAL '23 hours 59 minutes 59 seconds'
  GROUP BY hl.user_id
  ON CONFLICT (user_id, month_start) 
  DO UPDATE SET
    points_earned = EXCLUDED.points_earned,
    habits_completed = EXCLUDED.habits_completed,
    updated_at = NOW();
END;
$$ LANGUAGE plpgsql;

-- Update the trigger function with SECURITY DEFINER
CREATE OR REPLACE FUNCTION update_rankings_on_habit_complete()
RETURNS TRIGGER 
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Update weekly rankings
  PERFORM update_weekly_ranking();
  -- Update monthly rankings
  PERFORM update_monthly_ranking();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Add more permissive policies for users to manage their own rankings
CREATE POLICY "Users can manage own weekly rankings" 
ON weekly_rankings
FOR ALL 
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can manage own monthly rankings" 
ON monthly_rankings
FOR ALL 
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

SELECT 'Migration completed successfully!' as status;
```

3. 「Run」ボタンをクリック

4. 成功メッセージが表示されれば完了

### 方法2: ターミナルから実行

```bash
cd /Users/kurohonhomaretakashi/Desktop/habitraid
./execute_migration.sh
```

データベースパスワードを求められたら、Supabaseダッシュボードから取得:
1. https://supabase.com/dashboard/project/balvsjizjdqemriufqog/settings/database
2. 「Database password」セクションの「Reveal」をクリック

## 確認方法

1. アプリを再起動
2. 習慣の「完了」ボタンをクリック
3. エラーが表示されなければ成功

## トラブルシューティング

もしまだエラーが発生する場合:
1. ブラウザのキャッシュをクリア
2. アプリを完全に再起動
3. Supabaseダッシュボードで直接SQLを実行

## 修正内容

- トリガー関数に`SECURITY DEFINER`属性を追加
- 関数がデータベース所有者の権限で実行されるように変更
- RLSポリシーをより柔軟に設定