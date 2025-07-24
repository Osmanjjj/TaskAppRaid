-- Step 1: Drop existing types if they exist and recreate
DO $$ 
BEGIN
    -- Drop existing types if they exist
    DROP TYPE IF EXISTS item_rarity CASCADE;
    DROP TYPE IF EXISTS item_type CASCADE;
END $$;

-- Create ENUM types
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

-- Add indexes only if they don't exist
CREATE INDEX IF NOT EXISTS idx_items_item_type ON items(item_type);
CREATE INDEX IF NOT EXISTS idx_items_rarity ON items(rarity);
CREATE INDEX IF NOT EXISTS idx_items_is_character ON items(is_character);