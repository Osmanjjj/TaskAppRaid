#!/usr/bin/env python3
"""
Supabase SQL実行スクリプト
このスクリプトはSupabaseのREST APIを使用してデータベース操作を行います
注意: DDL文（CREATE TABLE, ALTER TABLE等）はREST API経由では実行できません
"""

import requests
import json
import sys

# Supabase設定
SUPABASE_URL = "https://balvsjizjdqemriufqog.supabase.co"
SUPABASE_ANON_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA"

def execute_sql(sql_file_path=None, sql_content=None):
    """SQLを実行（REST API経由で可能な操作のみ）"""
    
    if sql_file_path:
        with open(sql_file_path, 'r') as f:
            sql_content = f.read()
    
    if not sql_content:
        print("エラー: SQLが指定されていません")
        return False
    
    print("=" * 60)
    print("実行するSQL:")
    print(sql_content)
    print("=" * 60)
    
    # REST APIではDDL文を実行できないため、警告を表示
    if any(keyword in sql_content.upper() for keyword in ['CREATE TABLE', 'ALTER TABLE', 'DROP TABLE', 'GRANT', 'DROP POLICY']):
        print("\n⚠️ 警告: DDL文（CREATE TABLE, ALTER TABLE等）はREST API経由では実行できません")
        print("これらのSQLはSupabaseダッシュボードのSQL Editorから直接実行する必要があります")
        print("\n手順:")
        print("1. https://app.supabase.com にログイン")
        print("2. プロジェクトを選択")
        print("3. SQL Editorを開く")
        print("4. 上記のSQLをコピー＆ペーストして実行")
        return False
    
    # データ操作（INSERT, UPDATE, DELETE, SELECT）のみ実行可能
    headers = {
        "apikey": SUPABASE_ANON_KEY,
        "Authorization": f"Bearer {SUPABASE_ANON_KEY}",
        "Content-Type": "application/json"
    }
    
    # ここでREST API経由でのデータ操作を実装
    # 例: INSERT, UPDATE, DELETE操作
    
    return True

def check_tables():
    """テーブルの存在確認"""
    headers = {
        "apikey": SUPABASE_ANON_KEY,
        "Authorization": f"Bearer {SUPABASE_ANON_KEY}",
        "Content-Type": "application/json"
    }
    
    print("\n現在のテーブルアクセス状況:")
    
    tables = ['guilds', 'guild_members', 'guild_quests']
    for table in tables:
        try:
            response = requests.get(
                f"{SUPABASE_URL}/rest/v1/{table}?limit=1",
                headers=headers
            )
            if response.status_code == 200:
                print(f"✓ {table}: アクセス可能")
            else:
                print(f"✗ {table}: エラー {response.status_code}")
        except Exception as e:
            print(f"✗ {table}: {e}")

if __name__ == "__main__":
    # コマンドライン引数からSQLファイルパスを取得
    if len(sys.argv) > 1:
        sql_file = sys.argv[1]
        execute_sql(sql_file_path=sql_file)
    else:
        # デフォルトのギルドテーブル作成SQL
        guild_sql = """
-- ギルドテーブル作成SQL
-- 注意: このSQLはSupabaseダッシュボードから直接実行してください

-- 既存のテーブルを削除
DROP TABLE IF EXISTS guild_quests CASCADE;
DROP TABLE IF EXISTS guild_members CASCADE;
DROP TABLE IF EXISTS guilds CASCADE;

-- ギルドテーブル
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
        """
        execute_sql(sql_content=guild_sql)
    
    # テーブルの状態を確認
    check_tables()