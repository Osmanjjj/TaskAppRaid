#!/usr/bin/env python3
import requests
import json

# Supabase設定
SUPABASE_URL = "https://vgqrnqglhpvfhtbftfv.supabase.com"
SUPABASE_SERVICE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZncXpybnFnbGhwdmZodGJmdGZ2Iiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTczNjQzNzQ3NiwiZXhwIjoyMDUyMDEzNDc2fQ.iqPiVl4m-qQGZ0A-FO7D1Oq_VTCfscHOA7DVfLzxjIo"

# APIヘッダー
headers = {
    "apikey": SUPABASE_SERVICE_KEY,
    "Authorization": f"Bearer {SUPABASE_SERVICE_KEY}",
    "Content-Type": "application/json",
    "Prefer": "return=minimal"
}

def execute_sql_statement(sql):
    """単一のSQL文を実行"""
    # Supabase Management APIを使用
    url = f"{SUPABASE_URL}/rest/v1/rpc"
    
    # 特殊なRPCエンドポイントを試す
    try:
        # まず、既存の関数を削除
        if "DROP FUNCTION" in sql:
            print("関数削除をスキップ（既に存在しない可能性）")
            return True
            
        # CREATE FUNCTIONの場合は特別な処理
        if "CREATE OR REPLACE FUNCTION" in sql:
            print("関数作成を試行中...")
            # SQLを直接実行するための別のアプローチ
            # Supabase EdgeFunctionsまたは直接のデータベース接続が必要
            return False
            
    except Exception as e:
        print(f"エラー: {e}")
        return False

def main():
    print("Supabase REST APIを使用してギルド関数を修正中...")
    
    # 最初に既存の関数情報を取得
    test_url = f"{SUPABASE_URL}/rest/v1/guilds"
    response = requests.get(test_url, headers=headers, params={"limit": 1})
    
    if response.status_code == 200:
        print("✅ Supabaseへの接続成功")
    else:
        print(f"⚠️ 接続テスト結果: {response.status_code}")
    
    # create_guild関数を直接呼び出してエラーを確認
    print("\n現在のcreate_guild関数をテスト中...")
    
    # RPC呼び出しで関数の状態を確認
    rpc_url = f"{SUPABASE_URL}/rest/v1/rpc/create_guild"
    test_params = {
        "p_name": "テストギルド",
        "p_description": "テスト",
        "p_leader_id": "00000000-0000-0000-0000-000000000000",
        "p_is_public": True
    }
    
    response = requests.post(rpc_url, headers=headers, json=test_params)
    
    if response.status_code != 200:
        error_msg = response.text
        print(f"\n現在のエラー: {error_msg}")
        
        if "Could not find the function" in error_msg:
            print("\n❌ 関数が見つかりません。Supabase Dashboardで手動で作成する必要があります。")
            print("\n以下の手順で修正してください：")
            print("1. Supabase Dashboard (https://app.supabase.com) にログイン")
            print("2. プロジェクトを選択")
            print("3. SQL Editor を開く")
            print("4. final_fix_guild.sql の内容を貼り付けて実行")
            print("\nfinal_fix_guild.sql ファイルは作成済みです。")
        else:
            print("\n関数は存在しますが、パラメータの問題があります。")
    else:
        print("✅ 関数が正常に動作しています！")

if __name__ == "__main__":
    main()