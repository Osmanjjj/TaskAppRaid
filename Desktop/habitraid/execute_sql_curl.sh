#!/bin/bash

# Supabase設定
SUPABASE_URL="https://vgqrnqglhpvfhtbftfv.supabase.co"
SUPABASE_SERVICE_KEY="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZncXpybnFnbGhwdmZodGJmdGZ2Iiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTczNjQzNzQ3NiwiZXhwIjoyMDUyMDEzNDc2fQ.iqPiVl4m-qQGZ0A-FO7D1Oq_VTCfscHOA7DVfLzxjIo"

# SQLコマンド
SQL_COMMANDS=(
  "DROP FUNCTION IF EXISTS create_guild CASCADE"
  "DROP FUNCTION IF EXISTS public.create_guild CASCADE"
  "CREATE OR REPLACE FUNCTION public.create_guild(p_name TEXT, p_description TEXT, p_leader_id UUID, p_is_public BOOLEAN DEFAULT true) RETURNS UUID LANGUAGE plpgsql SECURITY DEFINER AS \$\$ DECLARE v_guild_id UUID; v_existing_guild UUID; BEGIN SELECT guild_id INTO v_existing_guild FROM guild_members WHERE user_id = p_leader_id LIMIT 1; IF v_existing_guild IS NOT NULL THEN RAISE EXCEPTION '既に他のギルドに所属しています'; END IF; INSERT INTO guilds (name, description, leader_id, member_count, is_public, created_at, updated_at) VALUES (p_name, p_description, p_leader_id, 1, p_is_public, NOW(), NOW()) RETURNING id INTO v_guild_id; INSERT INTO guild_members (guild_id, user_id, role, joined_at) VALUES (v_guild_id, p_leader_id, 'leader', NOW()); BEGIN INSERT INTO guild_chat (guild_id, user_id, message, is_system_message, created_at) VALUES (v_guild_id, p_leader_id, 'ギルドが作成されました！', true, NOW()); EXCEPTION WHEN undefined_table THEN NULL; WHEN OTHERS THEN NULL; END; RETURN v_guild_id; END; \$\$"
  "ALTER FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) OWNER TO postgres"
  "GRANT EXECUTE ON FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) TO authenticated"
  "GRANT EXECUTE ON FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) TO anon"
  "GRANT EXECUTE ON FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) TO service_role"
)

echo "SQLコマンドを実行中..."

for i in "${!SQL_COMMANDS[@]}"; do
  echo "コマンド $((i+1)) を実行中..."
  
  # curlを使用してREST APIにSQLを送信
  RESPONSE=$(curl -s -X POST \
    "${SUPABASE_URL}/rest/v1/rpc/exec_sql" \
    -H "apikey: ${SUPABASE_SERVICE_KEY}" \
    -H "Authorization: Bearer ${SUPABASE_SERVICE_KEY}" \
    -H "Content-Type: application/json" \
    -d "{\"query\": \"${SQL_COMMANDS[$i]}\"}")
  
  if [[ "$RESPONSE" == *"error"* ]]; then
    echo "警告: $RESPONSE"
  else
    echo "✅ コマンド $((i+1)) 成功"
  fi
done

echo "✅ 全てのSQLコマンドの実行が完了しました！"