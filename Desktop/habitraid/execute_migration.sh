#!/bin/bash

# Load environment variables
source .env

# Extract project ID from SUPABASE_URL
PROJECT_ID=$(echo $SUPABASE_URL | sed 's/https:\/\/\([^.]*\).*/\1/')

echo "Project ID: $PROJECT_ID"
echo "Applying migration to fix weekly_rankings RLS..."

# Read the SQL file
SQL_CONTENT=$(cat supabase/migrations/20250912_fix_weekly_rankings_rls.sql)

# Execute each SQL statement via Supabase REST API
# Note: We'll use the SQL editor endpoint with service role key

# First, let's try using psql directly if available
if command -v psql &> /dev/null; then
    echo "Using psql to apply migration..."
    
    # Extract database URL components
    DB_HOST="aws-0-ap-northeast-1.pooler.supabase.com"
    DB_NAME="postgres"
    DB_USER="postgres.${PROJECT_ID}"
    
    echo "Please enter the database password (find it in Supabase Dashboard > Settings > Database):"
    read -s DB_PASSWORD
    
    PGPASSWORD=$DB_PASSWORD psql \
        -h $DB_HOST \
        -U $DB_USER \
        -d $DB_NAME \
        -f supabase/migrations/20250912_fix_weekly_rankings_rls.sql
    
    if [ $? -eq 0 ]; then
        echo "✅ Migration applied successfully!"
    else
        echo "❌ Migration failed"
    fi
else
    echo "psql not found. Please install PostgreSQL client or apply the migration manually."
    echo ""
    echo "You can apply the migration by:"
    echo "1. Go to https://supabase.com/dashboard/project/${PROJECT_ID}/sql/new"
    echo "2. Copy and paste the contents of supabase/migrations/20250912_fix_weekly_rankings_rls.sql"
    echo "3. Click 'Run'"
fi