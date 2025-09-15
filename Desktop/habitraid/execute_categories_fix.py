#!/usr/bin/env python3
"""
カテゴリーテーブルを作成するスクリプト
"""

import psycopg2

# データベース接続情報
DB_HOST = "db.balvsjizjdqemriufqog.supabase.co"
DB_NAME = "postgres"
DB_USER = "postgres"
DB_PASSWORD = "@kuromoto0715"
DB_PORT = 6543

def execute_sql():
    """SQLを実行"""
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
        conn.autocommit = True
        cursor = conn.cursor()
        print("✅ 接続成功")
        
        # 1. habit_categoriesテーブルを作成
        print("\n🔧 habit_categoriesテーブルを作成...")
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS habit_categories (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                icon TEXT,
                color TEXT,
                sort_order INTEGER DEFAULT 0,
                created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
                updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
            )
        """)
        print("  ✅ テーブル作成完了")
        
        # 2. デフォルトカテゴリーを挿入
        print("\n📝 デフォルトカテゴリーを挿入...")
        categories = [
            ('health', '健康', '❤️', '#FF6B6B', 1),
            ('fitness', 'フィットネス', '💪', '#4ECDC4', 2),
            ('learning', '学習', '📚', '#45B7D1', 3),
            ('work', '仕事', '💼', '#96CEB4', 4),
            ('mindfulness', 'マインドフルネス', '🧘', '#DDA0DD', 5),
            ('other', 'その他', '📌', '#A0A0A0', 6)
        ]
        
        for cat in categories:
            cursor.execute("""
                INSERT INTO habit_categories (id, name, icon, color, sort_order) 
                VALUES (%s, %s, %s, %s, %s)
                ON CONFLICT (id) DO NOTHING
            """, cat)
            print(f"  ✅ {cat[1]} カテゴリー追加")
        
        # 3. RLSポリシーを設定
        print("\n🔒 RLSポリシーを設定...")
        cursor.execute("ALTER TABLE habit_categories ENABLE ROW LEVEL SECURITY")
        
        cursor.execute("""
            CREATE POLICY IF NOT EXISTS "Everyone can view categories" 
            ON habit_categories FOR SELECT 
            USING (true)
        """)
        print("  ✅ RLSポリシー設定完了")
        
        # 4. habitsテーブルにcategory_idカラムを追加
        print("\n🔧 habitsテーブルを更新...")
        cursor.execute("""
            ALTER TABLE habits 
            ADD COLUMN IF NOT EXISTS category_id TEXT
        """)
        print("  ✅ category_idカラム追加完了")
        
        print("\n✅ すべての修正が完了しました！")
        return True
        
    except Exception as e:
        print(f"\n❌ エラー: {e}")
        return False
        
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()

if __name__ == "__main__":
    print("=" * 50)
    print("カテゴリーテーブル修正スクリプト")
    print("=" * 50)
    execute_sql()