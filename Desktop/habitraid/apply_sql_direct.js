const { Client } = require('pg');
const fs = require('fs');

// データベース接続設定
const client = new Client({
  connectionString: 'postgresql://postgres.vgqrnqglhpvfhtbftfv:%40kuromoto0715@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres',
  ssl: {
    rejectUnauthorized: false
  }
});

async function applySql() {
  try {
    console.log('データベースに接続中...');
    await client.connect();
    console.log('✅ 接続成功');

    // SQLファイルを読み込む
    const sql = fs.readFileSync('quick_fix_guild.sql', 'utf8');
    
    console.log('SQLを実行中...');
    
    // SQLを実行
    await client.query(sql);
    
    console.log('✅ create_guild関数の修正が完了しました！');
    
    // 関数のパラメータを確認
    const result = await client.query(`
      SELECT 
        parameter_name,
        data_type,
        parameter_default
      FROM information_schema.parameters
      WHERE specific_schema = 'public'
      AND specific_name = 'create_guild'
      ORDER BY ordinal_position;
    `);
    
    console.log('\ncreate_guild関数のパラメータ:');
    result.rows.forEach(row => {
      console.log(`  - ${row.parameter_name}: ${row.data_type}${row.parameter_default ? ' (default: ' + row.parameter_default + ')' : ''}`);
    });
    
  } catch (error) {
    console.error('❌ エラー:', error.message);
    console.error('詳細:', error.detail || '');
  } finally {
    await client.end();
    console.log('データベース接続を終了しました');
  }
}

applySql();