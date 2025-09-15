# Supabase MCP サーバー設定手順

## 1. Supabaseダッシュボードから接続情報を取得

1. Supabaseダッシュボードにアクセス:
   https://supabase.com/dashboard/project/balvsjizjdqemriufqog/settings/database

2. 以下の情報を取得:
   - **Host**: `aws-0-ap-northeast-1.pooler.supabase.com`
   - **Database name**: `postgres`
   - **Port**: `6543` (Transaction mode) または `5432` (Session mode)
   - **User**: `postgres.balvsjizjdqemriufqog`
   - **Password**: ダッシュボードから取得（デフォルトでは非表示）

## 2. データベース接続文字列の形式

```
postgresql://postgres.balvsjizjdqemriufqog:[YOUR-PASSWORD]@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres
```

## 3. MCP サーバーのインストール

```bash
npm install -g @modelcontextprotocol/server-postgres
```

## 4. Claude Codeの設定

Claude Codeアプリで:
1. 設定を開く（Cmd+,）
2. "MCP Servers"セクションに移動
3. "Add Server"をクリック
4. 以下の情報を入力:
   - Name: `supabase`
   - Type: `stdio`
   - Command: `npx`
   - Arguments: 
     ```
     @modelcontextprotocol/server-postgres
     postgresql://postgres.balvsjizjdqemriufqog:[YOUR-PASSWORD]@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres
     ```

## 5. 接続テスト

設定後、Claude Codeを再起動して、MCPサーバーが利用可能になったか確認。

## セキュリティ注意事項

- パスワードは環境変数として管理することを推奨
- 接続文字列をGitにコミットしないよう注意