const { createClient } = require('@supabase/supabase-js');
const fs = require('fs');
require('dotenv').config();

// Supabase設定（.envから読み込み）
const supabaseUrl = process.env.SUPABASE_URL || 'https://vgqrnqglhpvfhtbftfv.supabase.co';
const supabaseServiceKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZncXpybnFnbGhwdmZodGJmdGZ2Iiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTczNjQzNzQ3NiwiZXhwIjoyMDUyMDEzNDc2fQ.iqPiVl4m-qQGZ0A-FO7D1Oq_VTCfscHOA7DVfLzxjIo';

const supabase = createClient(supabaseUrl, supabaseServiceKey);

async function executeSql() {
  try {
    console.log('SQLファイルを読み込み中...');
    const sql = fs.readFileSync('final_fix_guild.sql', 'utf8');
    
    // コメントと空行を削除
    const cleanSql = sql
      .split('\n')
      .filter(line => !line.trim().startsWith('--') && line.trim() !== '')
      .join('\n');
    
    console.log('SQLを実行中...');
    
    // SQLを個別のステートメントに分割
    const statements = cleanSql.split(';').filter(s => s.trim());
    
    for (let i = 0; i < statements.length; i++) {
      const statement = statements[i].trim();
      if (!statement) continue;
      
      // SELECTステートメントは最後の確認用なのでスキップ
      if (statement.toUpperCase().startsWith('SELECT')) {
        console.log('確認用SELECTステートメントをスキップ');
        continue;
      }
      
      console.log(`ステートメント ${i + 1} を実行中...`);
      console.log(statement.substring(0, 50) + '...');
      
      try {
        // Supabase Admin APIを使用してSQLを実行
        const response = await fetch(`${supabaseUrl}/rest/v1/rpc/query_raw`, {
          method: 'POST',
          headers: {
            'apikey': supabaseServiceKey,
            'Authorization': `Bearer ${supabaseServiceKey}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            query: statement + ';'
          })
        });
        
        if (!response.ok) {
          const error = await response.text();
          console.log(`警告: ${error}`);
          // エラーでも続行（DROPが失敗しても問題ない）
        } else {
          console.log(`✅ ステートメント ${i + 1} 成功`);
        }
      } catch (error) {
        console.log(`警告: ${error.message}`);
        // エラーでも続行
      }
    }
    
    console.log('\n✅ SQLの実行が完了しました！');
    
    // 関数が作成されたか確認
    console.log('\n関数の存在を確認中...');
    const { data, error } = await supabase
      .rpc('get_function_info', { func_name: 'create_guild' })
      .single();
    
    if (data) {
      console.log('create_guild関数が正常に作成されました！');
    } else if (error) {
      console.log('関数の確認でエラー:', error.message);
    }
    
  } catch (error) {
    console.error('❌ エラー:', error.message);
  }
}

executeSql();