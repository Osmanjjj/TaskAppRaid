#!/usr/bin/env python3
"""
データベースの問題を修正するスクリプト
"""

import psycopg2
from psycopg2 import sql

# データベース接続情報
DB_HOST = "aws-0-ap-southeast-1.pooler.supabase.com"
DB_NAME = "postgres"
DB_USER = "postgres.balvsjizjdqemriufqog"
DB_PASSWORD = "@kuromoto0715"
DB_PORT = 6543

def fix_database():
    """データベースの問題を修正"""
    conn = None
    cursor = None
    
    try:
        # データベースに接続
        print("📡 Supabaseデータベースに接続中...")
        conn = psycopg2.connect(
            host=DB_HOST,
            database=DB_NAME,
            user=DB_USER,
            password=DB_PASSWORD,
            port=DB_PORT
        )
        cursor = conn.cursor()
        print("✅ 接続成功")
        
        # 1. habit_logsテーブルのnotesカラムをnull許可に変更
        print("\n🔧 habit_logsテーブルを修正中...")
        try:
            cursor.execute("""
                ALTER TABLE habit_logs 
                ALTER COLUMN notes DROP NOT NULL
            """)
            print("  ✅ notesカラムをnull許可に変更")
        except Exception as e:
            if "does not exist" in str(e):
                print("  ℹ️  notesカラムが存在しないか、既にnull許可です")
            else:
                print(f"  ⚠️  エラー: {e}")
        
        # 2. habit_logsテーブルの構造を確認
        print("\n📋 habit_logsテーブルの構造を確認...")
        cursor.execute("""
            SELECT column_name, data_type, is_nullable, column_default
            FROM information_schema.columns
            WHERE table_name = 'habit_logs'
            ORDER BY ordinal_position
        """)
        
        columns = cursor.fetchall()
        if columns:
            print("  カラム一覧:")
            for col in columns:
                nullable = "NULL可" if col[2] == 'YES' else "NOT NULL"
                default = f" (デフォルト: {col[3]})" if col[3] else ""
                print(f"    - {col[0]}: {col[1]} [{nullable}]{default}")
        else:
            print("  ⚠️  habit_logsテーブルが見つかりません")
        
        # 変更をコミット
        conn.commit()
        print("\n✅ すべての変更が正常に適用されました")
        
    except Exception as e:
        print(f"\n❌ エラーが発生しました: {e}")
        if conn:
            conn.rollback()
            
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()
            print("\n🔌 データベース接続を終了しました")

if __name__ == "__main__":
    print("=" * 50)
    print("データベース修正スクリプト")
    print("=" * 50)
    fix_database()