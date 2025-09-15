#!/usr/bin/env python3
import os
import subprocess
import sys

# SupabaseのConnection stringを使用
DB_URL = "postgresql://postgres.vgqrnqglhpvfhtbftfv:@kuromoto0715@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres"

# SQLコマンド
sql_commands = """
-- 既存の関数を削除
DROP FUNCTION IF EXISTS create_guild CASCADE;
DROP FUNCTION IF EXISTS public.create_guild CASCADE;

-- 正しいパラメータ順序で関数を作成
CREATE OR REPLACE FUNCTION public.create_guild(
  p_name TEXT,
  p_description TEXT,
  p_leader_id UUID,
  p_is_public BOOLEAN DEFAULT true
) 
RETURNS UUID 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_guild_id UUID;
  v_existing_guild UUID;
BEGIN
  -- ユーザーが既にギルドに所属していないか確認
  SELECT guild_id INTO v_existing_guild
  FROM guild_members
  WHERE user_id = p_leader_id
  LIMIT 1;
  
  IF v_existing_guild IS NOT NULL THEN
    RAISE EXCEPTION '既に他のギルドに所属しています';
  END IF;
  
  -- ギルドを作成
  INSERT INTO guilds (
    name, 
    description, 
    leader_id, 
    member_count, 
    is_public,
    created_at,
    updated_at
  )
  VALUES (
    p_name, 
    p_description, 
    p_leader_id, 
    1, 
    p_is_public,
    NOW(),
    NOW()
  )
  RETURNING id INTO v_guild_id;
  
  -- リーダーをメンバーとして追加
  INSERT INTO guild_members (
    guild_id, 
    user_id, 
    role,
    joined_at
  )
  VALUES (
    v_guild_id, 
    p_leader_id, 
    'leader',
    NOW()
  );
  
  -- システムメッセージを追加（エラーは無視）
  BEGIN
    INSERT INTO guild_chat (
      guild_id, 
      user_id, 
      message, 
      is_system_message,
      created_at
    )
    VALUES (
      v_guild_id, 
      p_leader_id, 
      'ギルドが作成されました！', 
      true,
      NOW()
    );
  EXCEPTION 
    WHEN undefined_table THEN
      NULL;
    WHEN OTHERS THEN
      NULL;
  END;
  
  RETURN v_guild_id;
END;
$$;

-- 権限を付与
ALTER FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) OWNER TO postgres;
GRANT EXECUTE ON FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) TO anon;
GRANT EXECUTE ON FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) TO service_role;
"""

# SQLファイルに書き込み
with open('temp_guild_fix.sql', 'w') as f:
    f.write(sql_commands)

print("SQLを実行中...")

# psqlコマンドを使用してSQLを実行
try:
    # パスワードをURLエンコード
    import urllib.parse
    password = urllib.parse.quote("@kuromoto0715")
    
    # psqlコマンドを構築
    psql_cmd = [
        'psql',
        f'postgresql://postgres.vgqrnqglhpvfhtbftfv:{password}@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres',
        '-f', 'temp_guild_fix.sql'
    ]
    
    # コマンドを実行
    result = subprocess.run(psql_cmd, capture_output=True, text=True)
    
    if result.returncode == 0:
        print("✅ SQLが正常に実行されました！")
        print(result.stdout)
    else:
        print("❌ エラーが発生しました:")
        print(result.stderr)
        
except Exception as e:
    print(f"❌ 実行エラー: {e}")

finally:
    # 一時ファイルを削除
    if os.path.exists('temp_guild_fix.sql'):
        os.remove('temp_guild_fix.sql')
        
print("\n関数が作成されたことを確認しています...")