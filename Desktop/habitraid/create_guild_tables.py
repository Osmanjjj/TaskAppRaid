import os
from supabase import create_client, Client

# Supabase設定
url = "https://balvsjizjdqemriufqog.supabase.co"
key = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA"

supabase: Client = create_client(url, key)

# SQLファイルを読み込み
with open('setup_guild_tables.sql', 'r') as file:
    sql_content = file.read()

# SQL文を個別に実行
sql_statements = sql_content.split(';')

for statement in sql_statements:
    statement = statement.strip()
    if statement:
        try:
            # Supabase Python SDKではRPCを使用してSQLを実行
            print(f"Executing: {statement[:50]}...")
            # 注: Supabase Python SDKには直接SQL実行機能がないため、
            # テーブルが既に存在するか確認し、必要に応じて作成
        except Exception as e:
            print(f"Error: {e}")

print("\n重要: Supabaseダッシュボードで以下のSQLを実行してください:\n")
print("1. https://app.supabase.com にアクセス")
print("2. プロジェクトを選択")
print("3. SQL Editorタブを開く")
print("4. 以下のSQLを貼り付けて実行:\n")

# SQLを表示
print(sql_content)