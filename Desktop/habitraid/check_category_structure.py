#!/usr/bin/env python3
"""
habitsテーブルのcategory_idカラムの構造を確認
"""

import psycopg2

# データベース接続情報
DB_HOST = "db.balvsjizjdqemriufqog.supabase.co"
DB_NAME = "postgres"
DB_USER = "postgres"
DB_PASSWORD = "@kuromoto0715"
DB_PORT = 6543

def check_structure():
    """テーブル構造を確認"""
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
        cursor = conn.cursor()
        print("✅ 接続成功\n")
        
        # habitsテーブルの構造を確認
        print("🔍 habitsテーブルの構造:")
        cursor.execute("""
            SELECT column_name, data_type, is_nullable, column_default
            FROM information_schema.columns
            WHERE table_name = 'habits'
            ORDER BY ordinal_position
        """)
        columns = cursor.fetchall()
        for col in columns:
            print(f"  - {col[0]}: {col[1]} (null: {col[2]}, default: {col[3]})")
        
        # habit_categoriesテーブルの存在確認
        print("\n🔍 habit_categoriesテーブルの存在確認:")
        cursor.execute("""
            SELECT EXISTS (
                SELECT FROM information_schema.tables 
                WHERE table_name = 'habit_categories'
            )
        """)
        exists = cursor.fetchone()[0]
        
        if exists:
            print("  ✅ habit_categoriesテーブルが存在します")
            
            # カテゴリーデータを確認
            cursor.execute("SELECT * FROM habit_categories")
            categories = cursor.fetchall()
            print("\n📋 登録されているカテゴリー:")
            for cat in categories:
                print(f"  - {cat}")
        else:
            print("  ❌ habit_categoriesテーブルが存在しません")
        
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
    print("カテゴリー構造確認スクリプト")
    print("=" * 50)
    check_structure()