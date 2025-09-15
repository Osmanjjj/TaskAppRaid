#!/bin/bash

# MCP Supabase サーバー設定スクリプト

echo "=== Supabase MCP サーバー設定 ==="
echo ""
echo "このスクリプトはClaude CodeにSupabase MCPサーバーを設定します。"
echo ""
echo "必要な情報:"
echo "1. Supabaseダッシュボードにアクセス:"
echo "   https://supabase.com/dashboard/project/balvsjizjdqemriufqog/settings/database"
echo ""
echo "2. Database Passwordを取得してください"
echo ""
read -sp "Supabase Database Password を入力: " DB_PASSWORD
echo ""

# パスワードをURLエンコード
URL_ENCODED_PASSWORD=$(printf '%s' "$DB_PASSWORD" | xxd -plain | tr -d '\n' | sed 's/\(..\)/%\1/g')

# 接続文字列を作成
DB_URL="postgresql://postgres.balvsjizjdqemriufqog:${URL_ENCODED_PASSWORD}@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres"

echo ""
echo "接続テスト中..."

# psqlを使って接続テスト（タイムアウト付き）
export PGPASSWORD="${DB_PASSWORD}"
export PGCONNECT_TIMEOUT=5
psql "$DB_URL" -c "SELECT 1" > /dev/null 2>&1
CONNECTION_RESULT=$?
unset PGPASSWORD
unset PGCONNECT_TIMEOUT

if [ $CONNECTION_RESULT -eq 0 ]; then
    echo "✅ 接続成功！"
    echo ""
    echo "次のステップ:"
    echo "1. Claude Codeを開く"
    echo "2. 設定 (Cmd+,) を開く"
    echo "3. 'MCP Servers' セクションに移動"
    echo "4. 'Add Server' をクリック"
    echo "5. 以下の情報を入力:"
    echo ""
    echo "   Name: supabase"
    echo "   Type: stdio"
    echo "   Command: npx"
    echo "   Arguments:"
    echo "   @modelcontextprotocol/server-postgres"
    echo "   $DB_URL"
    echo ""
    echo "6. 'Save' をクリック"
    echo "7. Claude Codeを再起動"
else
    echo "❌ 接続失敗"
    echo ""
    echo "考えられる原因:"
    echo "1. パスワードが正しくない"
    echo "2. ネットワーク接続の問題"
    echo "3. Supabaseのデータベースが一時停止している"
    echo ""
    echo "デバッグ情報:"
    echo "接続URL (パスワードは非表示): postgresql://postgres.balvsjizjdqemriufqog:****@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres"
    echo ""
    echo "手動で接続テストするには:"
    echo "PGPASSWORD='YOUR_PASSWORD' psql 'postgresql://postgres.balvsjizjdqemriufqog:YOUR_PASSWORD@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres' -c 'SELECT 1'"
fi