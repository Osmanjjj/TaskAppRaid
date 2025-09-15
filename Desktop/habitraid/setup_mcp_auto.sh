#!/bin/bash

# MCP Supabase サーバー自動設定スクリプト

echo "=== Supabase MCP サーバー自動設定 ==="
echo ""

# パスワードを直接設定（環境変数として使用）
DB_PASSWORD='@Kuromoto0715'

# パスワードをURLエンコード（@を%40に変換）
URL_ENCODED_PASSWORD='%40Kuromoto0715'

# 接続文字列を作成
DB_URL="postgresql://postgres.balvsjizjdqemriufqog:${URL_ENCODED_PASSWORD}@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres"
DB_URL_FOR_PSQL="postgresql://postgres.balvsjizjdqemriufqog@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres"

echo "接続テスト中..."

# psqlを使って接続テスト
export PGPASSWORD="${DB_PASSWORD}"
export PGCONNECT_TIMEOUT=5
psql "$DB_URL_FOR_PSQL" -c "SELECT 1" > /dev/null 2>&1
CONNECTION_RESULT=$?
unset PGPASSWORD
unset PGCONNECT_TIMEOUT

if [ $CONNECTION_RESULT -eq 0 ]; then
    echo "✅ 接続成功！"
    echo ""
    
    # .env.mcpファイルを更新
    echo "# MCP Server Configuration for Supabase" > .env.mcp
    echo "# このファイルをGitにコミットしないでください！" >> .env.mcp
    echo "" >> .env.mcp
    echo "# Supabase Database URL" >> .env.mcp
    echo "SUPABASE_DB_URL=${DB_URL}" >> .env.mcp
    
    echo ".env.mcpファイルを更新しました"
    echo ""
    
    # Claude Codeの設定ファイルを確認
    CLAUDE_CONFIG_DIR="$HOME/.claude"
    CLAUDE_CONFIG_FILE="$CLAUDE_CONFIG_DIR/claude_desktop_config.json"
    
    echo "Claude Code設定ファイルを確認中..."
    
    if [ ! -d "$CLAUDE_CONFIG_DIR" ]; then
        echo "Claude Code設定ディレクトリを作成中..."
        mkdir -p "$CLAUDE_CONFIG_DIR"
    fi
    
    # 既存の設定をバックアップ
    if [ -f "$CLAUDE_CONFIG_FILE" ]; then
        cp "$CLAUDE_CONFIG_FILE" "${CLAUDE_CONFIG_FILE}.backup"
        echo "既存の設定をバックアップしました: ${CLAUDE_CONFIG_FILE}.backup"
    fi
    
    # MCP設定を作成
    cat > "$CLAUDE_CONFIG_FILE" << EOF
{
  "mcpServers": {
    "supabase": {
      "command": "npx",
      "args": [
        "@modelcontextprotocol/server-postgres",
        "${DB_URL}"
      ],
      "env": {}
    }
  }
}
EOF
    
    echo "✅ Claude Code設定を更新しました"
    echo ""
    echo "=== 設定完了！ ==="
    echo ""
    echo "次のステップ:"
    echo "1. Claude Codeを再起動してください"
    echo "2. MCPサーバーが自動的に起動します"
    echo "3. Supabaseデータベースにアクセスできるようになります"
    echo ""
    echo "テストするには、Claude Codeで以下のコマンドを実行:"
    echo "  SELECT * FROM users LIMIT 5;"
    
else
    echo "❌ 接続失敗"
    echo ""
    echo "デバッグ情報:"
    echo "接続をテスト中..."
    
    # より詳細なデバッグ
    export PGPASSWORD="${DB_PASSWORD}"
    psql "$DB_URL_FOR_PSQL" -c "SELECT 1"
    unset PGPASSWORD
fi