-- Drop existing functions
DROP FUNCTION IF EXISTS public.perform_gacha(UUID, UUID, INTEGER);
DROP FUNCTION IF EXISTS public.get_character_collection(UUID, public.item_type);
DROP FUNCTION IF EXISTS public.update_updated_at_column();

-- Drop existing triggers
DROP TRIGGER IF EXISTS update_items_updated_at ON public.items;
DROP TRIGGER IF EXISTS update_character_inventory_updated_at ON public.character_inventory;
DROP TRIGGER IF EXISTS update_gacha_pools_updated_at ON public.gacha_pools;