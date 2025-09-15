#!/usr/bin/env python3
"""
Supabase SQL実行スクリプト（PAT使用版）
Personal Access Tokenを使用してDDL文を実行します
"""

import requests
import json
import sys

# Supabase設定
SUPABASE_URL = "https://balvsjizjdqemriufqog.supabase.co"
SUPABASE_PAT = "sbp_32b2921ca2706f5bd4c58c9a6434a4d104c93def"

def execute_sql_with_pat(sql_content):
    """PATを使用してSQLを実行"""
    
    print("=" * 60)
    print("実行するSQL:")
    print(sql_content[:500] + "..." if len(sql_content) > 500 else sql_content)
    print("=" * 60)
    
    # Supabase Management APIのエンドポイント
    # プロジェクトIDを取得（URLから）
    project_ref = SUPABASE_URL.split('//')[1].split('.')[0]
    
    headers = {
        "Authorization": f"Bearer {SUPABASE_PAT}",
        "Content-Type": "application/json"
    }
    
    # SQL実行エンドポイント
    endpoint = f"https://api.supabase.com/v1/projects/{project_ref}/database/query"
    
    payload = {
        "query": sql_content
    }
    
    try:
        response = requests.post(endpoint, headers=headers, json=payload)
        
        if response.status_code in [200, 201]:
            print("✓ SQL実行成功!")
            result = response.json()
            if result:
                print("結果:")
                print(json.dumps(result, indent=2, ensure_ascii=False))
            return True
        else:
            print(f"✗ SQL実行失敗: {response.status_code}")
            print(f"エラー: {response.text}")
            return False
            
    except Exception as e:
        print(f"✗ エラー: {e}")
        return False

if __name__ == "__main__":
    # ギルドテーブル修正SQL
    guild_fix_sql = """
-- 既存のテーブルを削除
DROP TABLE IF EXISTS guild_quests CASCADE;
DROP TABLE IF EXISTS guild_members CASCADE;
DROP TABLE IF EXISTS guilds CASCADE;

-- ギルドテーブルを再作成（外部キー制約なし）
CREATE TABLE guilds (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    icon_url TEXT,
    leader_id UUID,
    max_members INTEGER DEFAULT 30,
    member_count INTEGER DEFAULT 1,
    level INTEGER DEFAULT 1,
    experience INTEGER DEFAULT 0,
    is_public BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ギルドメンバーテーブル
CREATE TABLE guild_members (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    guild_id UUID REFERENCES guilds(id) ON DELETE CASCADE,
    user_id UUID,
    role VARCHAR(50) DEFAULT 'member',
    contribution_points INTEGER DEFAULT 0,
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(guild_id, user_id)
);

-- ギルドクエストテーブル
CREATE TABLE guild_quests (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    guild_id UUID REFERENCES guilds(id) ON DELETE CASCADE,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    target_type VARCHAR(50) NOT NULL,
    target_value INTEGER NOT NULL,
    current_value INTEGER DEFAULT 0,
    rewards JSONB,
    start_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    end_date TIMESTAMP WITH TIME ZONE NOT NULL,
    status VARCHAR(50) DEFAULT 'active',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- RLSを無効化
ALTER TABLE guilds DISABLE ROW LEVEL SECURITY;
ALTER TABLE guild_members DISABLE ROW LEVEL SECURITY;
ALTER TABLE guild_quests DISABLE ROW LEVEL SECURITY;

-- 権限を付与
GRANT ALL ON guilds TO authenticated;
GRANT ALL ON guild_members TO authenticated;
GRANT ALL ON guild_quests TO authenticated;
GRANT ALL ON guilds TO anon;
GRANT ALL ON guild_members TO anon;
GRANT ALL ON guild_quests TO anon;

-- インデックスを作成
CREATE INDEX IF NOT EXISTS idx_guilds_leader_id ON guilds(leader_id);
CREATE INDEX IF NOT EXISTS idx_guild_members_user_id ON guild_members(user_id);
CREATE INDEX IF NOT EXISTS idx_guild_members_guild_id ON guild_members(guild_id);
CREATE INDEX IF NOT EXISTS idx_guild_quests_guild_id ON guild_quests(guild_id);
"""
    
    execute_sql_with_pat(guild_fix_sql)
    
    # テーブル確認
    print("\n=== テーブル作成確認 ===")
    check_sql = """
SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'public' 
AND table_name IN ('guilds', 'guild_members', 'guild_quests');
"""
    execute_sql_with_pat(check_sql)