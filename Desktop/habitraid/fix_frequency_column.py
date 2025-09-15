#!/usr/bin/env python3
"""
habitsテーブルのfrequencyカラムをJSONB型に修正するスクリプト
"""

import psycopg2
import json

# データベース接続情報
DB_HOST = "db.balvsjizjdqemriufqog.supabase.co"
DB_NAME = "postgres"
DB_USER = "postgres"
DB_PASSWORD = "@kuromoto0715"
DB_PORT = 6543

def execute_fix():
    """frequencyカラムを修正"""
    conn = None
    cursor = None
    
    try:
        print("📡 データベースに接続中...")
        conn = psycopg2.connect(
            host=DB_HOST,
            database=DB_NAME,
            user=DB_USER,
            password=DB_PASSWORD,
            port=DB_PORT
        )
        conn.autocommit = False
        cursor = conn.cursor()
        print("✅ 接続成功")
        
        # 1. 現在のfrequencyカラムの型を確認
        print("\n🔍 現在のfrequencyカラムの型を確認...")
        cursor.execute("""
            SELECT column_name, data_type 
            FROM information_schema.columns 
            WHERE table_name = 'habits' AND column_name = 'frequency'
        """)
        result = cursor.fetchone()
        if result:
            print(f"  現在の型: {result[1]}")
        
        # 2. 一時カラムを作成
        print("\n🔧 一時カラムを作成...")
        cursor.execute("""
            ALTER TABLE habits 
            ADD COLUMN IF NOT EXISTS frequency_new JSONB
        """)
        print("  ✅ 一時カラム作成完了")
        
        # 3. 既存のデータを確認
        print("\n📊 既存データを確認...")
        cursor.execute("SELECT id, frequency FROM habits WHERE frequency_new IS NULL")
        habits = cursor.fetchall()
        print(f"  変換対象: {len(habits)}件")
        
        # 4. 既存データを新しい形式に変換
        print("\n🔄 データを変換中...")
        for habit_id, frequency in habits:
            frequency_json = None
            
            if frequency is None:
                frequency_json = {"type": "daily"}
            elif isinstance(frequency, str):
                if frequency == 'daily':
                    frequency_json = {"type": "daily"}
                elif frequency == 'weekly':
                    frequency_json = {"type": "weekly"}
                else:
                    # JSONとしてパースを試みる
                    try:
                        frequency_json = json.loads(frequency)
                    except:
                        frequency_json = {"type": "daily"}
            elif isinstance(frequency, dict):
                frequency_json = frequency
            else:
                frequency_json = {"type": "daily"}
            
            cursor.execute("""
                UPDATE habits 
                SET frequency_new = %s::jsonb
                WHERE id = %s
            """, (json.dumps(frequency_json), habit_id))
            
        print(f"  ✅ {len(habits)}件のデータを変換完了")
        
        # 5. 古いカラムを削除して新しいカラムをリネーム
        print("\n🔧 カラムを置き換え...")
        cursor.execute("ALTER TABLE habits DROP COLUMN IF EXISTS frequency")
        cursor.execute("ALTER TABLE habits RENAME COLUMN frequency_new TO frequency")
        print("  ✅ カラム置き換え完了")
        
        # 6. デフォルト値とNOT NULL制約を設定
        print("\n⚙️ 制約を設定...")
        cursor.execute("""
            ALTER TABLE habits 
            ALTER COLUMN frequency SET DEFAULT '{"type": "daily"}'::jsonb
        """)
        cursor.execute("""
            ALTER TABLE habits 
            ALTER COLUMN frequency SET NOT NULL
        """)
        print("  ✅ 制約設定完了")
        
        # 7. 結果を確認
        print("\n✅ 修正結果を確認...")
        cursor.execute("SELECT id, title, frequency FROM habits LIMIT 5")
        results = cursor.fetchall()
        for r in results:
            print(f"  - {r[1]}: {r[2]}")
        
        # コミット
        conn.commit()
        print("\n✅ すべての修正が完了しました！")
        print("習慣の作成が正常に動作するはずです。")
        return True
        
    except Exception as e:
        print(f"\n❌ エラー: {e}")
        if conn:
            conn.rollback()
        return False
        
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()

if __name__ == "__main__":
    print("=" * 50)
    print("Frequency カラム修正スクリプト")
    print("=" * 50)
    execute_fix()