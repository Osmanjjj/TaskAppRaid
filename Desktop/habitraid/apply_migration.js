const fs = require('fs');
const https = require('https');

// Read environment variables
require('dotenv').config();

const SUPABASE_URL = process.env.SUPABASE_URL;
const SUPABASE_ANON_KEY = process.env.SUPABASE_ANON_KEY;

// Extract project ID from URL
const projectId = SUPABASE_URL.match(/https:\/\/([^.]+)\.supabase\.co/)[1];

// Read the migration SQL
const migrationSQL = fs.readFileSync('./supabase/migrations/20250912_fix_weekly_rankings_rls.sql', 'utf8');

// Prepare the request
const postData = JSON.stringify({
  query: migrationSQL
});

const options = {
  hostname: `${projectId}.supabase.co`,
  port: 443,
  path: '/rest/v1/rpc/exec_sql',
  method: 'POST',
  headers: {
    'Content-Type': 'application/json',
    'Content-Length': Buffer.byteLength(postData),
    'apikey': SUPABASE_ANON_KEY,
    'Authorization': `Bearer ${SUPABASE_ANON_KEY}`
  }
};

const req = https.request(options, (res) => {
  let data = '';

  res.on('data', (chunk) => {
    data += chunk;
  });

  res.on('end', () => {
    console.log('Migration result:', res.statusCode);
    if (data) {
      console.log('Response:', data);
    }
    if (res.statusCode === 200 || res.statusCode === 204) {
      console.log('✅ Migration applied successfully!');
    } else {
      console.log('❌ Migration failed');
    }
  });
});

req.on('error', (error) => {
  console.error('Error:', error);
});

req.write(postData);
req.end();