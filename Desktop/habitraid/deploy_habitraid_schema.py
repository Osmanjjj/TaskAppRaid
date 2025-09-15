#!/usr/bin/env python3
"""
HabitRaid Schema Deployment Script
Splits and executes the schema in logical chunks to avoid errors
"""

import psycopg2
import re
import sys

# Database connection parameters
DB_CONFIG = {
    'host': 'db.balvsjizjdqemriufqog.supabase.co',
    'port': 5432,
    'database': 'postgres',
    'user': 'postgres',
    'password': '@kuromoto0715',
    'sslmode': 'require'
}

def split_sql_file(filename):
    """Split SQL file into logical chunks"""
    with open(filename, 'r') as f:
        content = f.read()
    
    # Define sections to execute separately
    sections = {
        '1_types': [],
        '2_core_tables': [],
        '3_habit_tables': [],
        '4_battle_tables': [],
        '5_crystal_tables': [],
        '6_raid_tables': [],
        '7_guild_tables': [],
        '8_social_tables': [],
        '9_monetization_tables': [],
        '10_analytics_tables': [],
        '11_indexes': [],
        '12_rls_policies': [],
        '13_functions': [],
        '14_triggers': [],
        '15_initial_data': [],
        '16_grants': []
    }
    
    # Parse SQL and categorize statements
    statements = re.split(r';\s*\n', content)
    
    for stmt in statements:
        stmt = stmt.strip()
        if not stmt:
            continue
            
        # Categorize based on content
        if 'CREATE TYPE' in stmt:
            sections['1_types'].append(stmt)
        elif 'user_profiles' in stmt or 'CREATE TABLE user_profiles' in stmt:
            sections['2_core_tables'].append(stmt)
        elif any(x in stmt for x in ['habit_category', 'habit_difficulty', 'habits', 'habit_logs', 'habit_streaks']):
            sections['3_habit_tables'].append(stmt)
        elif any(x in stmt for x in ['bp_transactions', 'battle_points']):
            sections['4_battle_tables'].append(stmt)
        elif any(x in stmt for x in ['crystals', 'crystal_transactions']):
            sections['5_crystal_tables'].append(stmt)
        elif any(x in stmt for x in ['raid_bosses', 'raid_battles', 'raid_participants']):
            sections['6_raid_tables'].append(stmt)
        elif any(x in stmt for x in ['guilds', 'guild_members', 'guild_quests', 'guild_chat']):
            sections['7_guild_tables'].append(stmt)
        elif any(x in stmt for x in ['friendships', 'supports', 'rankings']):
            sections['8_social_tables'].append(stmt)
        elif any(x in stmt for x in ['subscription_plans', 'subscriptions', 'battle_pass', 'user_battle_passes']):
            sections['9_monetization_tables'].append(stmt)
        elif any(x in stmt for x in ['user_events', 'daily_stats']):
            sections['10_analytics_tables'].append(stmt)
        elif 'CREATE INDEX' in stmt:
            sections['11_indexes'].append(stmt)
        elif 'CREATE POLICY' in stmt or 'ALTER TABLE' in stmt and 'ENABLE ROW LEVEL SECURITY' in stmt:
            sections['12_rls_policies'].append(stmt)
        elif 'CREATE OR REPLACE FUNCTION' in stmt or 'CREATE FUNCTION' in stmt:
            sections['13_functions'].append(stmt)
        elif 'CREATE TRIGGER' in stmt:
            sections['14_triggers'].append(stmt)
        elif 'INSERT INTO' in stmt:
            sections['15_initial_data'].append(stmt)
        elif 'GRANT' in stmt:
            sections['16_grants'].append(stmt)
    
    return sections

def execute_section(cur, section_name, statements):
    """Execute a section of SQL statements"""
    if not statements:
        return True, 0
    
    success_count = 0
    failed_count = 0
    
    print(f"\n📦 Executing {section_name}...")
    
    for stmt in statements:
        if not stmt.strip():
            continue
            
        try:
            # Add semicolon if missing
            if not stmt.rstrip().endswith(';'):
                stmt += ';'
            
            cur.execute(stmt)
            success_count += 1
            
            # Extract table/function name for display
            if 'CREATE TABLE' in stmt:
                match = re.search(r'CREATE TABLE\s+(?:IF NOT EXISTS\s+)?(\w+)', stmt)
                if match:
                    print(f"  ✓ Table: {match.group(1)}")
            elif 'CREATE TYPE' in stmt:
                match = re.search(r'CREATE TYPE\s+(\w+)', stmt)
                if match:
                    print(f"  ✓ Type: {match.group(1)}")
            elif 'CREATE FUNCTION' in stmt or 'CREATE OR REPLACE FUNCTION' in stmt:
                match = re.search(r'FUNCTION\s+(\w+)', stmt)
                if match:
                    print(f"  ✓ Function: {match.group(1)}()")
            elif 'CREATE INDEX' in stmt:
                match = re.search(r'CREATE INDEX\s+(?:IF NOT EXISTS\s+)?(\w+)', stmt)
                if match:
                    print(f"  ✓ Index: {match.group(1)}")
            else:
                print(f"  ✓ Statement executed")
                
        except Exception as e:
            failed_count += 1
            error_msg = str(e)[:100]
            
            # Skip known errors
            if 'already exists' in error_msg:
                print(f"  ⚠️ Skipped (already exists)")
                success_count += 1
                failed_count -= 1
            else:
                print(f"  ✗ Error: {error_msg}")
    
    return failed_count == 0, success_count

def main():
    print("🚀 HabitRaid Schema Deployment")
    print("=" * 50)
    
    # Parse SQL file
    sections = split_sql_file('habitraid_complete_schema.sql')
    
    # Connect to database
    try:
        conn = psycopg2.connect(**DB_CONFIG)
        cur = conn.cursor()
        print("✅ Connected to database")
    except Exception as e:
        print(f"❌ Connection failed: {e}")
        return 1
    
    # Execute sections in order
    total_success = 0
    section_order = [
        ('1_types', 'Custom Types'),
        ('2_core_tables', 'Core Tables'),
        ('3_habit_tables', 'Habit Management'),
        ('4_battle_tables', 'Battle Points'),
        ('5_crystal_tables', 'Crystal System'),
        ('6_raid_tables', 'Raid System'),
        ('7_guild_tables', 'Guild System'),
        ('8_social_tables', 'Social Features'),
        ('9_monetization_tables', 'Monetization'),
        ('10_analytics_tables', 'Analytics'),
        ('11_indexes', 'Performance Indexes'),
        ('12_rls_policies', 'Row Level Security'),
        ('13_functions', 'Database Functions'),
        ('14_triggers', 'Triggers'),
        ('15_initial_data', 'Initial Data'),
        ('16_grants', 'Permissions')
    ]
    
    for section_key, section_name in section_order:
        statements = sections.get(section_key, [])
        if statements:
            success, count = execute_section(cur, section_name, statements)
            total_success += count
            
            if success:
                conn.commit()
            else:
                conn.rollback()
                print(f"  ⚠️ Section had errors, rolled back")
    
    # Verify tables
    print("\n📊 Verification...")
    important_tables = [
        'user_profiles', 'habits', 'habit_logs', 'crystals',
        'raid_battles', 'guilds', 'guild_members', 'friendships',
        'subscription_plans', 'battle_passes'
    ]
    
    verified = 0
    for table in important_tables:
        cur.execute(f"SELECT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = '{table}')")
        if cur.fetchone()[0]:
            print(f"  ✓ {table}")
            verified += 1
        else:
            print(f"  ✗ {table} NOT FOUND")
    
    print(f"\n📈 Summary:")
    print(f"  - Statements executed: {total_success}")
    print(f"  - Tables verified: {verified}/{len(important_tables)}")
    
    # Close connection
    cur.close()
    conn.close()
    
    print("\n🎉 HabitRaid database deployment complete!")
    return 0

if __name__ == "__main__":
    sys.exit(main())