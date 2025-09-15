#!/usr/bin/env python3
"""
habit_logsテーブルのポイントを確認
"""

import psycopg2

# データベース接続情報
DB_HOST = "db.balvsjizjdqemriufqog.supabase.co"
DB_NAME = "postgres"
DB_USER = "postgres"
DB_PASSWORD = "@kuromoto0715"
DB_PORT = 6543

def check_logs():
    """ログを確認"""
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
        
        # 最新のhabit_logsを確認
        print("🔍 最新の習慣ログ（上位10件）:")
        cursor.execute("""
            SELECT 
                hl.id,
                h.title,
                h.difficulty,
                hl.points,
                hl.streak_count,
                hl.completed_at
            FROM habit_logs hl
            JOIN habits h ON hl.habit_id = h.id
            ORDER BY hl.completed_at DESC
            LIMIT 10
        """)
        logs = cursor.fetchall()
        
        if logs:
            print(f"\n{'タイトル':<20} {'難易度':<10} {'ポイント':<10} {'ストリーク':<10} {'完了日時'}")
            print("-" * 70)
            for log in logs:
                _, title, difficulty, points, streak, completed_at = log
                print(f"{title[:20]:<20} {difficulty:<10} {points:<10} {streak:<10} {completed_at}")
        else:
            print("  ログがありません")
        
        # ユーザーの合計ポイントを確認
        print("\n🔍 ユーザーの合計ポイント:")
        cursor.execute("""
            SELECT 
                u.id,
                u.username,
                u.total_points,
                u.experience,
                u.level
            FROM users u
            WHERE u.total_points IS NOT NULL
            ORDER BY u.total_points DESC
            LIMIT 5
        """)
        users = cursor.fetchall()
        
        if users:
            print(f"\n{'ユーザー名':<20} {'合計ポイント':<15} {'経験値':<15} {'レベル'}")
            print("-" * 65)
            for user in users:
                _, username, total_points, experience, level = user
                print(f"{(username or 'Unknown')[:20]:<20} {total_points or 0:<15} {experience or 0:<15} {level or 1}")
        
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
    print("習慣ログ確認スクリプト")
    print("=" * 50)
    check_logs()