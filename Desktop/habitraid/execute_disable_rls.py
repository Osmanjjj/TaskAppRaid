import requests
import json

# Supabase設定
url = "https://balvsjizjdqemriufqog.supabase.co"
anon_key = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA"

# 注意: Supabase REST APIではDDL文（ALTER TABLE等）を直接実行できません
# 代わりに、テーブルの存在確認と簡単な権限チェックを行います

headers = {
    "apikey": anon_key,
    "Authorization": f"Bearer {anon_key}",
    "Content-Type": "application/json",
    "Prefer": "return=minimal"
}

print("⚠️ 重要: Supabase REST APIではDDL文を実行できません")
print("以下の手順でSupabaseダッシュボードから直接SQLを実行してください：\n")

sql_content = """-- Disable RLS for guild tables temporarily for testing
ALTER TABLE guilds DISABLE ROW LEVEL SECURITY;
ALTER TABLE guild_members DISABLE ROW LEVEL SECURITY;
ALTER TABLE guild_quests DISABLE ROW LEVEL SECURITY;

-- Drop existing policies if any
DROP POLICY IF EXISTS "Users can view public guilds" ON guilds;
DROP POLICY IF EXISTS "Guild leaders can update their guilds" ON guilds;
DROP POLICY IF EXISTS "Authenticated users can create guilds" ON guilds;
DROP POLICY IF EXISTS "Guild members can view their guild" ON guilds;

DROP POLICY IF EXISTS "Guild members can view members" ON guild_members;
DROP POLICY IF EXISTS "Users can join guilds" ON guild_members;
DROP POLICY IF EXISTS "Guild leaders can remove members" ON guild_members;
DROP POLICY IF EXISTS "Users can leave guilds" ON guild_members;

DROP POLICY IF EXISTS "Guild members can view quests" ON guild_quests;
DROP POLICY IF EXISTS "Guild leaders can create quests" ON guild_quests;
DROP POLICY IF EXISTS "Guild leaders can update quests" ON guild_quests;

-- Grant permissions to authenticated users
GRANT ALL ON guilds TO authenticated;
GRANT ALL ON guild_members TO authenticated;
GRANT ALL ON guild_quests TO authenticated;

-- Make sure sequences are accessible
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated;"""

print("=" * 60)
print(sql_content)
print("=" * 60)

print("\n📝 手順:")
print("1. https://app.supabase.com にログイン")
print("2. プロジェクトを選択")
print("3. 左側メニューの 'SQL Editor' をクリック")
print("4. 上記のSQLをコピー＆ペースト")
print("5. 'Run' ボタンをクリック")

# テーブルへのアクセステスト
print("\n現在のテーブルアクセス状況を確認中...")

try:
    # guildsテーブルにアクセステスト
    response = requests.get(
        f"{url}/rest/v1/guilds?limit=1",
        headers=headers
    )
    
    if response.status_code == 200:
        print("✓ guildsテーブルへのアクセス: 成功")
    else:
        print(f"✗ guildsテーブルへのアクセス: エラー {response.status_code}")
        print(f"  詳細: {response.text}")
        
    # guild_membersテーブルにアクセステスト
    response = requests.get(
        f"{url}/rest/v1/guild_members?limit=1",
        headers=headers
    )
    
    if response.status_code == 200:
        print("✓ guild_membersテーブルへのアクセス: 成功")
    else:
        print(f"✗ guild_membersテーブルへのアクセス: エラー {response.status_code}")
        print(f"  詳細: {response.text}")
        
except Exception as e:
    print(f"エラー: {e}")

print("\n⚠️ RLSが有効な場合、上記のSQLを実行してRLSを無効化してください")