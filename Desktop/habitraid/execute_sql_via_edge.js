const { createClient } = require('@supabase/supabase-js');

// Supabase設定
const supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
const supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';

const supabase = createClient(supabaseUrl, supabaseAnonKey);

async function testAndFixGuildFunction() {
  console.log('ギルド作成関数のテストと修正を実行中...');
  
  try {
    // 現在の関数をテスト
    console.log('\n1. 現在のcreate_guild関数をテスト中...');
    
    const { data, error } = await supabase.rpc('create_guild', {
      p_name: 'テストギルド',
      p_description: 'テスト説明',
      p_leader_id: '00000000-0000-0000-0000-000000000000',
      p_is_public: true
    });
    
    if (error) {
      console.log('❌ エラー:', error.message);
      
      if (error.message.includes('Could not find the function')) {
        console.log('\n関数が存在しません。');
      } else if (error.message.includes('in the schema')) {
        console.log('\nパラメータの順序が間違っています。');
        console.log('エラーメッセージから、関数が期待しているパラメータ順序を確認できます。');
      }
    } else {
      console.log('✅ 関数が正常に動作しています！');
      return;
    }
    
    // 修正が必要な場合
    console.log('\nℹ️ 修正が必要です。以下の手順で修正してください：');
    console.log('\n=== Supabase Dashboardでの修正手順 ===');
    console.log('1. https://app.supabase.com にアクセス');
    console.log('2. プロジェクト "balvsjizjdqemriufqog" を選択');
    console.log('3. SQL Editor を開く');
    console.log('4. final_fix_guild.sql の内容をコピー＆ペースト');
    console.log('5. "Run" ボタンをクリック');
    console.log('\nファイル: /Users/kurohonhomaretakashi/Desktop/habitraid/final_fix_guild.sql');
    
    // SQL内容を表示
    console.log('\n=== 実行するSQLの概要 ===');
    console.log('- 既存のcreate_guild関数を削除');
    console.log('- 正しいパラメータ順序で再作成:');
    console.log('  1. p_name TEXT (ギルド名)');
    console.log('  2. p_description TEXT (説明)');
    console.log('  3. p_leader_id UUID (リーダーID)');
    console.log('  4. p_is_public BOOLEAN (公開設定)');
    console.log('- 必要な権限を付与');
    
  } catch (err) {
    console.error('❌ 予期しないエラー:', err);
  }
}

testAndFixGuildFunction();