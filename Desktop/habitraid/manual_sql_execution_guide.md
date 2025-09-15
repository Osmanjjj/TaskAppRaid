# Manual SQL Execution Guide

Since the automated execution is encountering authentication issues, please follow these steps to manually execute the SQL from `final_fix_guild.sql`:

## Option 1: Supabase Dashboard (Recommended)

1. Go to [https://app.supabase.com](https://app.supabase.com)
2. Select your project: `balvsjizjdqemriufqog`
3. Navigate to **SQL Editor** in the left sidebar
4. Copy and paste the following SQL:

```sql
-- Final Fix for Guild Creation Function

-- 1. Remove all existing create_guild functions
DROP FUNCTION IF EXISTS create_guild CASCADE;
DROP FUNCTION IF EXISTS public.create_guild CASCADE;

-- 2. Create the function with correct parameter order
CREATE OR REPLACE FUNCTION public.create_guild(
  p_name TEXT,
  p_description TEXT,
  p_leader_id UUID,
  p_is_public BOOLEAN DEFAULT true
) 
RETURNS UUID 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_guild_id UUID;
  v_existing_guild UUID;
BEGIN
  -- Check if user is already in a guild
  SELECT guild_id INTO v_existing_guild
  FROM guild_members
  WHERE user_id = p_leader_id
  LIMIT 1;
  
  IF v_existing_guild IS NOT NULL THEN
    RAISE EXCEPTION '既に他のギルドに所属しています';
  END IF;
  
  -- Create guild
  INSERT INTO guilds (
    name, 
    description, 
    leader_id, 
    member_count, 
    is_public,
    created_at,
    updated_at
  )
  VALUES (
    p_name, 
    p_description, 
    p_leader_id, 
    1, 
    p_is_public,
    NOW(),
    NOW()
  )
  RETURNING id INTO v_guild_id;
  
  -- Add leader as member
  INSERT INTO guild_members (
    guild_id, 
    user_id, 
    role,
    joined_at
  )
  VALUES (
    v_guild_id, 
    p_leader_id, 
    'leader',
    NOW()
  );
  
  -- Add system message if guild_chat table exists
  BEGIN
    INSERT INTO guild_chat (
      guild_id, 
      user_id, 
      message, 
      is_system_message,
      created_at
    )
    VALUES (
      v_guild_id, 
      p_leader_id, 
      'ギルドが作成されました！', 
      true,
      NOW()
    );
  EXCEPTION 
    WHEN undefined_table THEN
      NULL;
    WHEN OTHERS THEN
      NULL;
  END;
  
  RETURN v_guild_id;
END;
$$;

-- 3. Set permissions
ALTER FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) OWNER TO postgres;
GRANT EXECUTE ON FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) TO anon;
GRANT EXECUTE ON FUNCTION public.create_guild(TEXT, TEXT, UUID, BOOLEAN) TO service_role;

-- 4. Verify function creation
SELECT 
  proname as function_name,
  pronargs as num_args,
  proargnames as arg_names,
  proargtypes::regtype[] as arg_types
FROM pg_proc
WHERE proname = 'create_guild'
AND pronamespace = (SELECT oid FROM pg_namespace WHERE nspname = 'public');
```

5. Click **Run** to execute the SQL
6. You should see a successful result showing the function details

## Option 2: Database Direct Connection (Alternative)

If you have the database password, you can connect directly:

```bash
psql "postgresql://postgres:[YOUR-PASSWORD]@db.balvsjizjdqemriufqog.supabase.co:5432/postgres" -f final_fix_guild.sql
```

## Verification

After execution, the result should show:
- function_name: create_guild
- num_args: 4
- arg_names: {p_name,p_description,p_leader_id,p_is_public}
- arg_types: {text,text,uuid,boolean}

This confirms the function is created with the correct parameter order to fix the guild creation issue.