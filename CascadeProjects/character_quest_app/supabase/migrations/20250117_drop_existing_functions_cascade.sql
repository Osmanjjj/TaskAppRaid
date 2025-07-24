-- Drop existing triggers first
DROP TRIGGER IF EXISTS update_items_updated_at ON public.items;
DROP TRIGGER IF EXISTS update_character_inventory_updated_at ON public.character_inventory;
DROP TRIGGER IF EXISTS update_gacha_pools_updated_at ON public.gacha_pools;
DROP TRIGGER IF EXISTS update_user_profiles_updated_at ON public.user_profiles;
DROP TRIGGER IF EXISTS update_characters_updated_at ON public.characters;
DROP TRIGGER IF EXISTS update_daily_quests_updated_at ON public.daily_quests;
DROP TRIGGER IF EXISTS update_weekly_challenges_updated_at ON public.weekly_challenges;
DROP TRIGGER IF EXISTS update_tasks_updated_at ON public.tasks;
DROP TRIGGER IF EXISTS update_task_tags_updated_at ON public.task_tags;
DROP TRIGGER IF EXISTS update_task_comments_updated_at ON public.task_comments;
DROP TRIGGER IF EXISTS update_raids_updated_at ON public.raids;
DROP TRIGGER IF EXISTS update_guilds_updated_at ON public.guilds;
DROP TRIGGER IF EXISTS update_guild_members_updated_at ON public.guild_members;
DROP TRIGGER IF EXISTS update_guild_messages_updated_at ON public.guild_messages;

-- Drop all triggers that use update_updated_at_column
DO $$
DECLARE
    trigger_record RECORD;
BEGIN
    FOR trigger_record IN 
        SELECT DISTINCT trigger_name, event_object_table
        FROM information_schema.triggers
        WHERE trigger_schema = 'public'
        AND action_statement LIKE '%update_updated_at_column%'
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS %I ON %I;', 
                      trigger_record.trigger_name, 
                      trigger_record.event_object_table);
    END LOOP;
END $$;

-- Now drop the functions
DROP FUNCTION IF EXISTS public.perform_gacha(UUID, UUID, INTEGER);
DROP FUNCTION IF EXISTS public.get_character_collection(UUID, public.item_type);
DROP FUNCTION IF EXISTS public.update_updated_at_column() CASCADE;