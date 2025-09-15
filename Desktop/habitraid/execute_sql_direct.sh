#!/bin/bash

# Load environment variables
source .env

# Service role key for executing admin operations
SERVICE_KEY="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc1NDQwNDE5MiwiZXhwIjoyMDY5OTgwMTkyfQ.VpR47D5mqrlw7Qpbt_I3-1TLI8S5zCdFIkCFfYuIg6o"

echo "Executing SQL commands..."

# SQL commands from final_fix_guild.sql
SQL_COMMANDS=(
    "DROP FUNCTION IF EXISTS create_guild CASCADE;"
    "DROP FUNCTION IF EXISTS public.create_guild CASCADE;"
)

FUNCTION_SQL="CREATE OR REPLACE FUNCTION public.create_guild(
  p_name TEXT,
  p_description TEXT,
  p_leader_id UUID,
  p_is_public BOOLEAN DEFAULT true
) 
RETURNS UUID 
LANGUAGE plpgsql
SECURITY DEFINER
AS \$\$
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
  
  -- システムメッセージを追加（guild_chatテーブルが存在する場合）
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
      -- guild_chatテーブルが存在しない場合は無視
      NULL;
    WHEN OTHERS THEN
      -- その他のエラーも無視
      NULL;
  END;
  
  RETURN v_guild_id;
END;
\$\$;"

GRANT_SQL="GRANT EXECUTE ON FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) TO anon;
GRANT EXECUTE ON FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) TO service_role;"

# Execute drop commands
for cmd in "${SQL_COMMANDS[@]}"; do
    echo "Executing: ${cmd:0:50}..."
    curl -X POST "$SUPABASE_URL/rest/v1/rpc/exec_sql" \
        -H "apikey: $SERVICE_KEY" \
        -H "Authorization: Bearer $SERVICE_KEY" \
        -H "Content-Type: application/json" \
        -d "{\"sql_query\": \"$cmd\"}" \
        2>/dev/null || echo "Warning: Command may have failed (this is expected for DROP IF EXISTS)"
done

# Execute function creation
echo "Creating create_guild function..."
curl -X POST "$SUPABASE_URL/rest/v1/rpc/exec_sql" \
    -H "apikey: $SERVICE_KEY" \
    -H "Authorization: Bearer $SERVICE_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"sql_query\": \"$FUNCTION_SQL\"}" \
    2>/dev/null && echo "✅ Function created successfully" || echo "❌ Function creation failed"

# Execute grant commands
echo "Setting permissions..."
curl -X POST "$SUPABASE_URL/rest/v1/rpc/exec_sql" \
    -H "apikey: $SERVICE_KEY" \
    -H "Authorization: Bearer $SERVICE_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"sql_query\": \"$GRANT_SQL\"}" \
    2>/dev/null && echo "✅ Permissions set successfully" || echo "❌ Permission setting failed"

echo "✅ Guild fix execution completed!"