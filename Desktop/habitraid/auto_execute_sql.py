#!/usr/bin/env python3
"""
Supabase自動SQL実行スクリプト
PATキーを使用してSQLファイルを自動実行します
"""

import requests
import json
import sys
import os

# Supabase設定
SUPABASE_URL = "https://balvsjizjdqemriufqog.supabase.co"
SUPABASE_PAT = "sbp_32b2921ca2706f5bd4c58c9a6434a4d104c93def"

def execute_sql_file(sql_file_path):
    """SQLファイルを自動実行"""
    
    if not os.path.exists(sql_file_path):
        print(f"エラー: ファイルが見つかりません: {sql_file_path}")
        return False
    
    with open(sql_file_path, 'r') as f:
        sql_content = f.read()
    
    print("=" * 60)
    print(f"実行するSQLファイル: {sql_file_path}")
    print("=" * 60)
    
    # プロジェクトIDを取得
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
            print("✅ SQL実行成功!")
            
            # 結果があれば表示
            result = response.json()
            if result and len(result) > 0:
                print("\n実行結果:")
                # 最初の10件のみ表示
                for i, row in enumerate(result[:10]):
                    print(f"  {i+1}: {json.dumps(row, ensure_ascii=False)}")
                if len(result) > 10:
                    print(f"  ... 他 {len(result) - 10} 件")
            return True
        else:
            print(f"❌ SQL実行失敗: ステータスコード {response.status_code}")
            if response.text:
                try:
                    error = json.loads(response.text)
                    print(f"エラー詳細: {json.dumps(error, indent=2, ensure_ascii=False)}")
                except:
                    print(f"エラー: {response.text}")
            return False
            
    except Exception as e:
        print(f"❌ エラー: {e}")
        return False

def main():
    """メイン処理"""
    if len(sys.argv) < 2:
        print("使用方法: python3 auto_execute_sql.py <SQLファイルパス>")
        print("例: python3 auto_execute_sql.py guild_tables_complete_fix.sql")
        sys.exit(1)
    
    sql_file = sys.argv[1]
    
    # SQLファイル実行
    if execute_sql_file(sql_file):
        print("\n✅ すべてのSQL文が正常に実行されました")
    else:
        print("\n❌ SQL実行中にエラーが発生しました")
        sys.exit(1)

if __name__ == "__main__":
    main()