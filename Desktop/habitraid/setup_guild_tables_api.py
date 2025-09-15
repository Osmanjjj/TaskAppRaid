import requests
import json

# Supabase設定
url = "https://balvsjizjdqemriufqog.supabase.co"
anon_key = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA"

headers = {
    "apikey": anon_key,
    "Authorization": f"Bearer {anon_key}",
    "Content-Type": "application/json"
}

# テーブルの存在を確認
def check_table_exists(table_name):
    try:
        response = requests.get(
            f"{url}/rest/v1/{table_name}?limit=1",
            headers=headers
        )
        if response.status_code == 200:
            print(f"✓ テーブル '{table_name}' は既に存在します")
            return True
        else:
            print(f"✗ テーブル '{table_name}' が見つかりません")
            return False
    except Exception as e:
        print(f"エラー: {e}")
        return False

# テーブルの確認
tables = ["guilds", "guild_members", "guild_quests"]
missing_tables = []

for table in tables:
    if not check_table_exists(table):
        missing_tables.append(table)

if missing_tables:
    print(f"\n以下のテーブルが不足しています: {', '.join(missing_tables)}")
    print("\n⚠️ Supabaseダッシュボードで手動でSQLを実行する必要があります:")
    print("=" * 60)
    
    # SQLファイルの内容を表示
    with open('setup_guild_tables.sql', 'r') as f:
        sql_content = f.read()
    
    print(sql_content)
    print("=" * 60)
    print("\n📝 手順:")
    print("1. https://app.supabase.com にログイン")
    print("2. プロジェクトを選択")
    print("3. 左側メニューの 'SQL Editor' をクリック")
    print("4. 上記のSQLをコピー＆ペースト")
    print("5. 'Run' ボタンをクリック")
else:
    print("\n✅ すべてのギルドテーブルが存在します！")
    print("アプリでギルド機能が使用可能です。")