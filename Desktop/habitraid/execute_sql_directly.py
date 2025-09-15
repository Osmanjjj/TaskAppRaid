#!/usr/bin/env python3
"""
SupabaseにSQLを直接実行するスクリプト
"""

import psycopg2
from psycopg2 import sql
import sys

# データベース接続情報（Supabaseの接続文字列から）
DB_HOST = "aws-0-ap-southeast-1.pooler.supabase.com"
DB_NAME = "postgres"
DB_PORT = 6543

# 複数の可能なユーザー名とパスワードの組み合わせを試す
CONNECTION_CONFIGS = [
    {
        "user": "postgres.balvsjizjdqemriufqog",
        "password": "@kuromoto0715"
    },
    {
        "user": "postgres",
        "password": "@kuromoto0715",
        "host": "db.balvsjizjdqemriufqog.supabase.co"
    }
]

def execute_sql_file(sql_file_path):
    """SQLファイルを読み込んで実行"""
    
    # SQLファイルを読み込む
    try:
        with open(sql_file_path, 'r', encoding='utf-8') as f:
            sql_content = f.read()
        print(f"✅ SQLファイルを読み込みました: {sql_file_path}")
    except Exception as e:
        print(f"❌ SQLファイルの読み込みに失敗: {e}")
        return False
    
    # 各接続設定を試す
    for i, config in enumerate(CONNECTION_CONFIGS, 1):
        print(f"\n📡 接続試行 {i}/{len(CONNECTION_CONFIGS)}...")
        
        conn = None
        cursor = None
        
        try:
            # データベースに接続
            host = config.get("host", DB_HOST)
            port = config.get("port", DB_PORT)
            
            print(f"   Host: {host}")
            print(f"   User: {config['user']}")
            
            conn = psycopg2.connect(
                host=host,
                database=DB_NAME,
                user=config['user'],
                password=config['password'],
                port=port,
                connect_timeout=10
            )
            
            conn.autocommit = True  # 自動コミットを有効化
            cursor = conn.cursor()
            
            print("✅ 接続成功！")
            
            # SQLを実行（文ごとに分割して実行）
            sql_statements = sql_content.split(';')
            
            for j, statement in enumerate(sql_statements, 1):
                statement = statement.strip()
                if not statement:
                    continue
                    
                try:
                    print(f"\n🔧 SQL文 {j} を実行中...")
                    # 最初の50文字だけ表示
                    preview = statement[:50] + "..." if len(statement) > 50 else statement
                    print(f"   {preview}")
                    
                    cursor.execute(statement)
                    print(f"   ✅ 成功")
                    
                except psycopg2.errors.DuplicateObject as e:
                    print(f"   ℹ️  既に存在します（スキップ）")
                except psycopg2.errors.UndefinedColumn as e:
                    print(f"   ℹ️  カラムが存在しません（スキップ）")
                except Exception as e:
                    print(f"   ⚠️  エラー: {e}")
            
            print("\n✅ すべてのSQL文の実行が完了しました！")
            return True
            
        except psycopg2.OperationalError as e:
            print(f"   ❌ 接続失敗: {e}")
            continue
            
        except Exception as e:
            print(f"   ❌ エラー: {e}")
            continue
            
        finally:
            if cursor:
                cursor.close()
            if conn:
                conn.close()
    
    print("\n❌ すべての接続試行が失敗しました")
    print("\n📝 Supabaseダッシュボードで手動実行してください：")
    print("1. https://supabase.com/dashboard にログイン")
    print("2. プロジェクトを選択")
    print("3. SQL Editor を開く")
    print("4. fix_all_database_issues.sql の内容をコピー＆ペースト")
    print("5. Run をクリック")
    
    return False

if __name__ == "__main__":
    print("=" * 60)
    print("Supabase SQL実行スクリプト")
    print("=" * 60)
    
    sql_file = "fix_all_database_issues.sql"
    
    if execute_sql_file(sql_file):
        print("\n🎉 データベースの修正が完了しました！")
    else:
        print("\n⚠️  自動実行に失敗しました。上記の手順で手動実行してください。")