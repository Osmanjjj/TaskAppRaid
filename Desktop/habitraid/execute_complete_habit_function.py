#!/usr/bin/env python3
"""
complete_habit関数をSupabaseに作成するスクリプト
"""

from supabase import create_client
import os

# Supabase接続情報
SUPABASE_URL = "https://balvsjizjdqemriufqog.supabase.co"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA"
SERVICE_ROLE_KEY = "sbp_1d284e665421e38189cb968b58bc7ed535553326"  # PATトークンを使用

# 読み込むSQLファイル
sql_file = "create_complete_habit_function.sql"

def execute_sql():
    """SQLファイルを読み込んで実行"""
    try:
        # SQLファイルを読み込む
        with open(sql_file, 'r', encoding='utf-8') as f:
            sql_content = f.read()
        
        print(f"📄 {sql_file} を読み込みました")
        
        # Supabaseクライアントを作成（サービスロールキーを使用）
        supabase = create_client(SUPABASE_URL, SERVICE_ROLE_KEY)
        
        # SQLを実行
        print("🚀 complete_habit関数を作成中...")
        
        # 直接RPC経由でSQL実行はできないため、まずは習慣完了の簡易版を実装
        # 本来はSupabaseダッシュボードまたはmigrationファイルとして実行する必要がある
        
        print("\n⚠️  注意: complete_habit関数は直接Supabaseダッシュボードで実行する必要があります。")
        print("\n以下の手順で実行してください：")
        print("1. Supabaseダッシュボードにログイン")
        print("2. SQL Editorを開く")
        print("3. create_complete_habit_function.sqlの内容をコピー＆ペースト")
        print("4. Runボタンをクリック")
        
        # SQLファイルの内容を表示（確認用）
        print("\n📋 SQLファイルの内容:")
        print("-" * 50)
        print(sql_content[:500] + "..." if len(sql_content) > 500 else sql_content)
        print("-" * 50)
        
        return True
        
    except Exception as e:
        print(f"❌ エラー: {e}")
        return False

if __name__ == "__main__":
    print("=" * 50)
    print("complete_habit関数作成スクリプト")
    print("=" * 50)
    
    if execute_sql():
        print("\n✅ SQLファイルが準備されました。Supabaseダッシュボードで実行してください。")
    else:
        print("\n❌ エラーが発生しました。")