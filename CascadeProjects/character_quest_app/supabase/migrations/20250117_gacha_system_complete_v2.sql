-- Clean up any existing types and tables
DROP TABLE IF EXISTS gacha_history CASCADE;
DROP TABLE IF EXISTS gacha_pool_items CASCADE;
DROP TABLE IF EXISTS character_inventory CASCADE;
DROP TABLE IF EXISTS gacha_pools CASCADE;
DROP TABLE IF EXISTS items CASCADE;
DROP TYPE IF EXISTS item_rarity CASCADE;
DROP TYPE IF EXISTS item_type CASCADE;

-- Create ENUM types with explicit schema
CREATE TYPE public.item_rarity AS ENUM ('common', 'rare', 'epic', 'legendary');
CREATE TYPE public.item_type AS ENUM ('avatar', 'decoration', 'skin', 'effect');

-- Create items table
CREATE TABLE public.items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) NOT NULL,
  description TEXT,
  item_type public.item_type NOT NULL,
  rarity public.item_rarity NOT NULL,
  icon VARCHAR(100),
  color VARCHAR(20),
  image_url TEXT,
  effects JSONB DEFAULT '{}',
  is_character BOOLEAN DEFAULT false,
  character_stats JSONB,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create character_inventory table
CREATE TABLE public.character_inventory (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  character_id UUID NOT NULL REFERENCES public.characters(id) ON DELETE CASCADE,
  item_id UUID NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
  quantity INTEGER DEFAULT 1,
  is_equipped BOOLEAN DEFAULT false,
  is_new BOOLEAN DEFAULT true,
  acquired_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(character_id, item_id)
);

-- Create gacha_pools table
CREATE TABLE public.gacha_pools (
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

-- Create gacha_pool_items table
CREATE TABLE public.gacha_pool_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  pool_id UUID NOT NULL REFERENCES public.gacha_pools(id) ON DELETE CASCADE,
  item_id UUID NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
  weight INTEGER NOT NULL DEFAULT 100,
  is_featured BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(pool_id, item_id)
);

-- Create gacha_history table
CREATE TABLE public.gacha_history (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  character_id UUID NOT NULL REFERENCES public.characters(id) ON DELETE CASCADE,
  pool_id UUID NOT NULL REFERENCES public.gacha_pools(id),
  item_id UUID NOT NULL REFERENCES public.items(id),
  crystal_type VARCHAR(50) NOT NULL,
  crystal_spent INTEGER NOT NULL,
  pulled_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes
CREATE INDEX idx_items_item_type ON public.items(item_type);
CREATE INDEX idx_items_rarity ON public.items(rarity);
CREATE INDEX idx_items_is_character ON public.items(is_character);
CREATE INDEX idx_character_inventory_character_id ON public.character_inventory(character_id);
CREATE INDEX idx_character_inventory_item_id ON public.character_inventory(item_id);
CREATE INDEX idx_character_inventory_is_equipped ON public.character_inventory(is_equipped);
CREATE INDEX idx_character_inventory_is_new ON public.character_inventory(is_new);
CREATE INDEX idx_gacha_pools_is_active ON public.gacha_pools(is_active);
CREATE INDEX idx_gacha_pool_items_pool_id ON public.gacha_pool_items(pool_id);
CREATE INDEX idx_gacha_pool_items_item_id ON public.gacha_pool_items(item_id);
CREATE INDEX idx_gacha_history_character_id ON public.gacha_history(character_id);
CREATE INDEX idx_gacha_history_pool_id ON public.gacha_history(pool_id);
CREATE INDEX idx_gacha_history_pulled_at ON public.gacha_history(pulled_at);