-- Drop old perform_gacha function if exists
DROP FUNCTION IF EXISTS public.perform_gacha(UUID, UUID, INTEGER);

-- Create new perform_gacha function
CREATE OR REPLACE FUNCTION public.perform_gacha(
  p_character_id UUID,
  p_pool_id UUID,
  p_count INTEGER DEFAULT 1
)
RETURNS TABLE(
  item_id UUID,
  item_name VARCHAR,
  item_rarity item_rarity,
  is_new BOOLEAN
) AS $$
DECLARE
  v_crystal_type VARCHAR(50);
  v_cost_per_pull INTEGER;
  v_total_cost INTEGER;
  v_current_crystals INTEGER;
  v_pool_exists BOOLEAN;
  v_selected_item_id UUID;
  v_item_name VARCHAR;
  v_item_rarity item_rarity;
  v_is_new BOOLEAN;
BEGIN
  -- Check if pool exists and is active
  SELECT 
    EXISTS(SELECT 1 FROM public.gacha_pools WHERE id = p_pool_id AND is_active = true),
    cost_crystal_type,
    cost_amount
  INTO v_pool_exists, v_crystal_type, v_cost_per_pull
  FROM public.gacha_pools
  WHERE id = p_pool_id;
  
  IF NOT v_pool_exists THEN
    RAISE EXCEPTION 'Gacha pool not found or inactive';
  END IF;
  
  -- Calculate total cost
  v_total_cost := v_cost_per_pull * p_count;
  
  -- Check if character has enough crystals
  SELECT 
    CASE 
      WHEN v_crystal_type = 'blue' THEN COALESCE((SELECT amount FROM public.crystal_inventory WHERE character_id = p_character_id AND crystal_type = 'blue'), 0)
      WHEN v_crystal_type = 'red' THEN COALESCE((SELECT amount FROM public.crystal_inventory WHERE character_id = p_character_id AND crystal_type = 'red'), 0)
      ELSE 0
    END
  INTO v_current_crystals;
  
  IF v_current_crystals < v_total_cost THEN
    RAISE EXCEPTION 'Not enough crystals. Required: %, Current: %', v_total_cost, v_current_crystals;
  END IF;
  
  -- Deduct crystals
  IF v_crystal_type = 'blue' THEN
    UPDATE public.crystal_inventory 
    SET amount = amount - v_total_cost
    WHERE character_id = p_character_id AND crystal_type = 'blue';
  ELSIF v_crystal_type = 'red' THEN
    UPDATE public.crystal_inventory 
    SET amount = amount - v_total_cost
    WHERE character_id = p_character_id AND crystal_type = 'red';
  END IF;
  
  -- Perform gacha pulls
  FOR i IN 1..p_count LOOP
    -- Select random item based on weights
    WITH weighted_items AS (
      SELECT 
        gpi.item_id,
        i.name,
        i.rarity,
        SUM(gpi.weight) OVER (ORDER BY RANDOM() * gpi.weight DESC) as cumulative_weight,
        SUM(gpi.weight) OVER () as total_weight
      FROM public.gacha_pool_items gpi
      JOIN public.items i ON i.id = gpi.item_id
      WHERE gpi.pool_id = p_pool_id
    )
    SELECT item_id, name, rarity
    INTO v_selected_item_id, v_item_name, v_item_rarity
    FROM weighted_items
    WHERE cumulative_weight >= RANDOM() * total_weight
    ORDER BY cumulative_weight
    LIMIT 1;
    
    -- Add to inventory or update quantity
    INSERT INTO public.character_inventory (character_id, item_id, quantity, is_new)
    VALUES (p_character_id, v_selected_item_id, 1, true)
    ON CONFLICT (character_id, item_id) 
    DO UPDATE SET 
      quantity = public.character_inventory.quantity + 1,
      updated_at = CURRENT_TIMESTAMP
    RETURNING is_new INTO v_is_new;
    
    -- Record in history
    INSERT INTO public.gacha_history (character_id, pool_id, item_id, crystal_type, crystal_spent)
    VALUES (p_character_id, p_pool_id, v_selected_item_id, v_crystal_type, v_cost_per_pull);
    
    -- Return result
    item_id := v_selected_item_id;
    item_name := v_item_name;
    item_rarity := v_item_rarity;
    is_new := v_is_new;
    RETURN NEXT;
  END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Drop and recreate get_character_collection function
DROP FUNCTION IF EXISTS public.get_character_collection(UUID, item_type);

-- Helper function to get character collection
CREATE OR REPLACE FUNCTION public.get_character_collection(
  p_character_id UUID,
  p_item_type item_type DEFAULT NULL
)
RETURNS TABLE(
  all_items JSON,
  owned_items JSON
) AS $$
BEGIN
  RETURN QUERY
  WITH all_items_cte AS (
    SELECT 
      json_agg(
        json_build_object(
          'id', i.id,
          'name', i.name,
          'description', i.description,
          'item_type', i.item_type,
          'rarity', i.rarity,
          'icon', i.icon,
          'color', i.color,
          'image_url', i.image_url,
          'effects', i.effects,
          'is_character', i.is_character,
          'character_stats', i.character_stats
        )
      ) as items
    FROM public.items i
    WHERE p_item_type IS NULL OR i.item_type = p_item_type
  ),
  owned_items_cte AS (
    SELECT 
      json_agg(
        json_build_object(
          'inventory_id', ci.id,
          'quantity', ci.quantity,
          'is_equipped', ci.is_equipped,
          'is_new', ci.is_new,
          'acquired_at', ci.acquired_at,
          'item', json_build_object(
            'id', i.id,
            'name', i.name,
            'description', i.description,
            'item_type', i.item_type,
            'rarity', i.rarity,
            'icon', i.icon,
            'color', i.color,
            'image_url', i.image_url,
            'effects', i.effects,
            'is_character', i.is_character,
            'character_stats', i.character_stats
          )
        )
      ) as items
    FROM public.character_inventory ci
    JOIN public.items i ON i.id = ci.item_id
    WHERE ci.character_id = p_character_id
      AND (p_item_type IS NULL OR i.item_type = p_item_type)
  )
  SELECT 
    COALESCE(a.items, '[]'::json) as all_items,
    COALESCE(o.items, '[]'::json) as owned_items
  FROM all_items_cte a
  CROSS JOIN owned_items_cte o;
END;
$$ LANGUAGE plpgsql;

-- Create update_updated_at_column if not exists
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = CURRENT_TIMESTAMP;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply triggers only if they don't exist
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'update_items_updated_at') THEN
    CREATE TRIGGER update_items_updated_at BEFORE UPDATE ON public.items
      FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
  END IF;
  
  IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'update_character_inventory_updated_at') THEN
    CREATE TRIGGER update_character_inventory_updated_at BEFORE UPDATE ON public.character_inventory
      FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
  END IF;
  
  IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'update_gacha_pools_updated_at') THEN
    CREATE TRIGGER update_gacha_pools_updated_at BEFORE UPDATE ON public.gacha_pools
      FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
  END IF;
END $$;