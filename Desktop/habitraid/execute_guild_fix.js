const { createClient } = require('@supabase/supabase-js');
const fs = require('fs');
require('dotenv').config();

// Read from .env file
const supabaseUrl = process.env.SUPABASE_URL;
const supabaseServiceKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc1NDQwNDE5MiwiZXhwIjoyMDY5OTgwMTkyfQ.VpR47D5mqrlw7Qpbt_I3-1TLI8S5zCdFIkCFfYuIg6o';

console.log('Supabase URL:', supabaseUrl);

const supabase = createClient(supabaseUrl, supabaseServiceKey, {
  db: {
    schema: 'public'
  }
});

async function executeGuildFix() {
  try {
    console.log('Reading final_fix_guild.sql...');
    const sql = fs.readFileSync('final_fix_guild.sql', 'utf8');
    
    // Split into individual statements
    const statements = sql
      .split(';')
      .map(s => s.trim())
      .filter(s => s && !s.startsWith('--') && !s.toUpperCase().startsWith('SELECT'));
    
    console.log(`Found ${statements.length} SQL statements to execute...`);
    
    for (let i = 0; i < statements.length; i++) {
      const statement = statements[i];
      if (!statement) continue;
      
      console.log(`\nExecuting statement ${i + 1}:`);
      console.log(statement.substring(0, 100) + '...');
      
      try {
        // Use the SQL query endpoint directly
        const { data, error } = await supabase.rpc('exec_sql', {
          sql_query: statement + ';'
        });
        
        if (error) {
          console.log(`Warning: ${error.message}`);
          // Continue even if there are errors (e.g., DROP IF EXISTS may fail)
        } else {
          console.log(`✅ Statement ${i + 1} executed successfully`);
        }
      } catch (err) {
        console.log(`Warning: ${err.message}`);
        // Continue execution
      }
    }
    
    console.log('\n✅ Guild fix execution completed!');
    
    // Verify the function exists
    console.log('\nVerifying create_guild function...');
    const { data: functions, error: funcError } = await supabase
      .from('information_schema.routines')
      .select('*')
      .eq('routine_name', 'create_guild')
      .eq('routine_schema', 'public');
    
    if (functions && functions.length > 0) {
      console.log('✅ create_guild function exists!');
      console.log('Function details:', functions[0]);
    } else {
      console.log('❌ create_guild function not found');
      if (funcError) {
        console.log('Error:', funcError.message);
      }
    }
    
  } catch (error) {
    console.error('❌ Error:', error.message);
  }
}

executeGuildFix();