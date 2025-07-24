-- =============================================
-- 完全なガチャシステム（統合版）
-- 実行前に既存のテーブルを確認してください
-- =============================================

-- 1. ENUM型の作成（存在しない場合のみ）
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'item_rarity') THEN
        CREATE TYPE item_rarity AS ENUM ('common', 'rare', 'epic', 'legendary');
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'item_type') THEN
        CREATE TYPE item_type AS ENUM ('avatar', 'decoration', 'skin', 'effect');
    END IF;
END $$;

-- 2. itemsテーブル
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

-- 3. gacha_poolsテーブル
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

-- 4. character_inventoryテーブル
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

-- 5. gacha_pool_itemsテーブル
CREATE TABLE IF NOT EXISTS gacha_pool_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    pool_id UUID NOT NULL REFERENCES gacha_pools(id) ON DELETE CASCADE,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE CASCADE,
    weight INTEGER NOT NULL DEFAULT 100,
    is_featured BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(pool_id, item_id)
);

-- 6. gacha_historyテーブル
CREATE TABLE IF NOT EXISTS gacha_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    character_id UUID NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
    pool_id UUID NOT NULL REFERENCES gacha_pools(id),
    item_id UUID NOT NULL REFERENCES items(id),
    crystal_type VARCHAR(50) NOT NULL,
    crystal_spent INTEGER NOT NULL,
    pulled_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 7. インデックスの作成
CREATE INDEX IF NOT EXISTS idx_items_rarity ON items(rarity);
CREATE INDEX IF NOT EXISTS idx_items_is_character ON items(is_character);
CREATE INDEX IF NOT EXISTS idx_character_inventory_character_id ON character_inventory(character_id);
CREATE INDEX IF NOT EXISTS idx_gacha_history_character_id ON gacha_history(character_id);

-- 8. updated_atを自動更新するトリガー
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- トリガーの適用
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'update_items_updated_at') THEN
        CREATE TRIGGER update_items_updated_at 
        BEFORE UPDATE ON items
        FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'update_gacha_pools_updated_at') THEN
        CREATE TRIGGER update_gacha_pools_updated_at 
        BEFORE UPDATE ON gacha_pools
        FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'update_character_inventory_updated_at') THEN
        CREATE TRIGGER update_character_inventory_updated_at 
        BEFORE UPDATE ON character_inventory
        FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
    END IF;
END $$;