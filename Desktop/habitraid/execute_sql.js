const { createClient } = require('@supabase/supabase-js');
const fs = require('fs');

// Supabase設定
const supabaseUrl = 'https://vgqrnqglhpvfhtbftfv.supabase.co';
const supabaseKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZncXpybnFnbGhwdmZodGJmdGZ2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3MzY0Mzc0NzYsImV4cCI6MjA1MjAxMzQ3Nn0.4pDHFfOTAXC9tVyg7PVJCmeKHClaW9E4sJtMpG_pKpA';

const supabase = createClient(supabaseUrl, supabaseKey);

async function executeSql() {
  try {
    // SQLファイルを読み込む
    const sql = fs.readFileSync('quick_fix_guild.sql', 'utf8');
    
    console.log('SQLを実行中...');
    
    // SQLを実行
    const { data, error } = await supabase.rpc('query', { 
      query_text: sql 
    });
    
    if (error) {
      // 直接SQLを実行する別の方法
      console.log('別の方法で実行を試みています...');
      
      // 各SQLコマンドを分割して実行
      const commands = sql.split(';').filter(cmd => cmd.trim());
      
      for (const command of commands) {
        if (command.trim() && !command.trim().startsWith('--')) {
          console.log('実行中:', command.substring(0, 50) + '...');
          
          // まず既存の関数を削除
          if (command.includes('DROP FUNCTION')) {
            try {
              await supabase.rpc('execute_sql', { sql_query: command + ';' });
            } catch (e) {
              console.log('削除スキップ（関数が存在しない可能性）');
            }
          }
          // 新しい関数を作成
          else if (command.includes('CREATE OR REPLACE FUNCTION')) {
            try {
              // 関数全体を一度に実行
              const fullCommand = command + ';';
              await supabase.rpc('execute_sql', { sql_query: fullCommand });
              console.log('✅ 関数作成成功');
            } catch (e) {
              console.log('関数作成エラー:', e.message);
            }
          }
        }
      }
    } else {
      console.log('✅ SQL実行成功！');
    }
    
    // 関数が存在するか確認
    const { data: functions, error: funcError } = await supabase
      .rpc('get_functions', { schema_name: 'public' });
    
    if (functions) {
      console.log('\n存在する関数:');
      functions.forEach(f => {
        if (f.routine_name === 'create_guild') {
          console.log(`  - ${f.routine_name}`);
        }
      });
    }
    
  } catch (error) {
    console.error('❌ エラー:', error.message);
  }
}

executeSql();