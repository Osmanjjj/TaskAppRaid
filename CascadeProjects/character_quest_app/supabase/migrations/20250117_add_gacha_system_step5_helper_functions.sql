-- Helper function to get character collection
CREATE OR REPLACE FUNCTION get_character_collection(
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
    FROM items i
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
    FROM character_inventory ci
    JOIN items i ON i.id = ci.item_id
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

-- Update item timestamps trigger
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = CURRENT_TIMESTAMP;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply triggers
CREATE TRIGGER update_items_updated_at BEFORE UPDATE ON items
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_character_inventory_updated_at BEFORE UPDATE ON character_inventory
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_gacha_pools_updated_at BEFORE UPDATE ON gacha_pools
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();