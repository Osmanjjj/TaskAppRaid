#!/usr/bin/env python3
import psycopg2
import sys

# Supabaseデータベース接続情報
connection_string = "postgresql://postgres.vgqrnqglhpvfhtbftfv:%40kuromoto0715@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres"

try:
    # データベースに接続
    conn = psycopg2.connect(connection_string)
    cursor = conn.cursor()
    
    print("データベースに接続しました")
    
    # SQLファイルを読み込む
    with open('fix_guild_functions.sql', 'r') as file:
        sql_commands = file.read()
    
    # SQLを実行
    cursor.execute(sql_commands)
    
    # コミット
    conn.commit()
    
    print("✅ ギルド関数の修正が完了しました！")
    
    # 関数が正しく作成されたか確認
    cursor.execute("""
        SELECT 
            routine_name,
            parameter_name,
            parameter_mode,
            data_type,
            parameter_default
        FROM information_schema.parameters
        WHERE specific_schema = 'public'
        AND routine_name = 'create_guild'
        ORDER BY ordinal_position;
    """)
    
    params = cursor.fetchall()
    print("\ncreate_guild関数のパラメータ:")
    for param in params:
        print(f"  - {param[1]}: {param[3]} (mode: {param[2]}, default: {param[4]})")
    
    cursor.close()
    conn.close()
    
except Exception as e:
    print(f"❌ エラーが発生しました: {e}")
    sys.exit(1)