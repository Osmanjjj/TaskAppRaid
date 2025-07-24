-- Step 5: Create gacha_pool_items table
CREATE TABLE IF NOT EXISTS gacha_pool_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  pool_id UUID NOT NULL REFERENCES gacha_pools(id) ON DELETE CASCADE,
  item_id UUID NOT NULL REFERENCES items(id) ON DELETE CASCADE,
  weight INTEGER NOT NULL DEFAULT 100,
  is_featured BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(pool_id, item_id)
);

-- Add indexes
CREATE INDEX idx_gacha_pool_items_pool_id ON gacha_pool_items(pool_id);
CREATE INDEX idx_gacha_pool_items_item_id ON gacha_pool_items(item_id);

-- Step 6: Create gacha_history table
CREATE TABLE IF NOT EXISTS gacha_history (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  character_id UUID NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
  pool_id UUID NOT NULL REFERENCES gacha_pools(id),
  item_id UUID NOT NULL REFERENCES items(id),
  crystal_type VARCHAR(50) NOT NULL,
  crystal_spent INTEGER NOT NULL,
  pulled_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Add indexes
CREATE INDEX idx_gacha_history_character_id ON gacha_history(character_id);
CREATE INDEX idx_gacha_history_pool_id ON gacha_history(pool_id);
CREATE INDEX idx_gacha_history_pulled_at ON gacha_history(pulled_at);