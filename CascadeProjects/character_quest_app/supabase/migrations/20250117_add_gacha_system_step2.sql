-- Step 3: Create character_inventory table
CREATE TABLE IF NOT EXISTS character_inventory (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  character_id UUID NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
  item_id UUID NOT NULL REFERENCES items(id) ON DELETE CASCADE,
  quantity INTEGER DEFAULT 1,
  is_equipped BOOLEAN DEFAULT false,
  is_new BOOLEAN DEFAULT true,
  acquired_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(character_id, item_id)
);

-- Add indexes
CREATE INDEX idx_character_inventory_character_id ON character_inventory(character_id);
CREATE INDEX idx_character_inventory_item_id ON character_inventory(item_id);
CREATE INDEX idx_character_inventory_is_equipped ON character_inventory(is_equipped);
CREATE INDEX idx_character_inventory_is_new ON character_inventory(is_new);

-- Step 4: Create gacha_pools table
CREATE TABLE IF NOT EXISTS gacha_pools (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) NOT NULL,
  description TEXT,
  icon VARCHAR(100),
  color VARCHAR(20),
  cost_crystal_type VARCHAR(50) NOT NULL DEFAULT 'blue',
  cost_amount INTEGER NOT NULL DEFAULT 10,
  guarantee_type VARCHAR(50),
  guarantee_count INTEGER,
  is_active BOOLEAN DEFAULT true,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Add index
CREATE INDEX idx_gacha_pools_is_active ON gacha_pools(is_active);