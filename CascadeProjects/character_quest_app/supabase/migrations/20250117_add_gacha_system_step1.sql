-- Step 1: Create ENUM types
CREATE TYPE item_rarity AS ENUM ('common', 'rare', 'epic', 'legendary');
CREATE TYPE item_type AS ENUM ('avatar', 'decoration', 'skin', 'effect');

-- Step 2: Create items table
CREATE TABLE IF NOT EXISTS items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) NOT NULL,
  description TEXT,
  item_type item_type NOT NULL,
  rarity item_rarity NOT NULL,
  icon VARCHAR(100),
  color VARCHAR(20),
  image_url TEXT,
  effects JSONB DEFAULT '{}',
  is_character BOOLEAN DEFAULT false,
  character_stats JSONB,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Add indexes
CREATE INDEX idx_items_item_type ON items(item_type);
CREATE INDEX idx_items_rarity ON items(rarity);
CREATE INDEX idx_items_is_character ON items(is_character);