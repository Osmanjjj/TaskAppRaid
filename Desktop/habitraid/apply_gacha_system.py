#!/usr/bin/env python3
import psycopg2
import sys

# Supabaseデータベース接続情報
connection_string = "postgresql://postgres.vgqrnqglhpvfhtbftfv:%40kuromoto0715@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres"

try:
    # データベースに接続
    conn = psycopg2.connect(connection_string)
    cursor = conn.cursor()
    
    # SQLファイルを読み込む
    with open('setup_gacha_system.sql', 'r') as file:
        sql_commands = file.read()
    
    # SQLを実行
    cursor.execute(sql_commands)
    
    # コミット
    conn.commit()
    
    print("✅ ガチャシステムのセットアップが完了しました！")
    
    # テーブルが作成されたか確認
    cursor.execute("""
        SELECT table_name 
        FROM information_schema.tables 
        WHERE table_schema = 'public' 
        AND table_name IN ('gacha_pools', 'gacha_pool_items', 'gacha_history', 'gacha_pity')
        ORDER BY table_name;
    """)
    
    tables = cursor.fetchall()
    print("\n作成されたテーブル:")
    for table in tables:
        print(f"  - {table[0]}")
    
    # ガチャプールの確認
    cursor.execute("SELECT pool_name, pool_type, cost_type FROM gacha_pools WHERE is_active = true;")
    pools = cursor.fetchall()
    print("\nアクティブなガチャプール:")
    for pool in pools:
        print(f"  - {pool[0]} ({pool[1]}) - コスト: {pool[2]}")
    
    cursor.close()
    conn.close()
    
except Exception as e:
    print(f"❌ エラーが発生しました: {e}")
    sys.exit(1)