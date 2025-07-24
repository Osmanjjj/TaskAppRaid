-- Add character type to items (characters can be collected as items)
ALTER TABLE items 
ADD COLUMN IF NOT EXISTS is_character BOOLEAN DEFAULT false,
ADD COLUMN IF NOT EXISTS character_stats JSONB;

-- Character collection table (tracks collected characters)
CREATE TABLE IF NOT EXISTS character_collection (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    owner_character_id UUID REFERENCES characters(id) ON DELETE CASCADE,
    collected_character_item_id UUID REFERENCES items(id) ON DELETE CASCADE,
    obtained_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    is_active BOOLEAN DEFAULT false, -- Currently selected as companion
    experience INTEGER DEFAULT 0,
    level INTEGER DEFAULT 1,
    UNIQUE(owner_character_id, collected_character_item_id)
);

-- Create index for character collection
CREATE INDEX IF NOT EXISTS idx_character_collection_owner ON character_collection(owner_character_id);

-- Insert collectible characters as items
INSERT INTO items (name, description, item_type, rarity, icon, color, image_url, is_character, character_stats) VALUES
-- Common characters
('見習い騎士エルフ', '森の守護者を目指す若きエルフの騎士', 'avatar', 'common', 'person', '#228B22', 'assets/images/characters/elf_knight.png', true, 
 '{"hp": 100, "atk": 15, "def": 20, "speed": 25, "skill": "森の加護: 防御力+10%"}'),
 
('魔法使いの弟子ミミ', '魔法学院で修行中の元気な魔法使い', 'avatar', 'common', 'auto_fix_high', '#9370DB', 'assets/images/characters/mage_mimi.png', true,
 '{"hp": 80, "atk": 25, "def": 10, "speed": 20, "skill": "魔力増幅: 攻撃力+15%"}'),

('冒険者トム', '世界中を旅する陽気な冒険者', 'avatar', 'common', 'explore', '#CD853F', 'assets/images/characters/adventurer_tom.png', true,
 '{"hp": 120, "atk": 20, "def": 15, "speed": 30, "skill": "幸運: アイテムドロップ率+5%"}'),

-- Rare characters
('竜騎士リュウ', '竜と心を通わせる誇り高き騎士', 'avatar', 'rare', 'shield', '#4682B4', 'assets/images/characters/dragon_knight.png', true,
 '{"hp": 150, "atk": 30, "def": 35, "speed": 20, "skill": "竜の咆哮: 全ステータス+10%"}'),

('賢者ソフィア', '古代の知識を受け継ぐ神秘的な賢者', 'avatar', 'rare', 'psychology', '#FFD700', 'assets/images/characters/sage_sophia.png', true,
 '{"hp": 100, "atk": 35, "def": 20, "speed": 25, "skill": "知恵の光: 経験値獲得量+20%"}'),

('忍者カゲ', '影に潜む俊敏な忍者', 'avatar', 'rare', 'visibility_off', '#2F4F4F', 'assets/images/characters/ninja_kage.png', true,
 '{"hp": 110, "atk": 40, "def": 15, "speed": 45, "skill": "影分身: 回避率+25%"}'),

-- Epic characters
('聖騎士セラフィナ', '光の力を宿す高潔な聖騎士', 'avatar', 'epic', 'brightness_high', '#FFD700', 'assets/images/characters/holy_knight.png', true,
 '{"hp": 200, "atk": 45, "def": 50, "speed": 25, "skill": "聖なる守護: チーム全体の防御力+20%"}'),

('闇魔導士ノクス', '禁断の魔法を操る謎めいた魔導士', 'avatar', 'epic', 'dark_mode', '#4B0082', 'assets/images/characters/dark_mage.png', true,
 '{"hp": 130, "atk": 60, "def": 20, "speed": 30, "skill": "闇の波動: 敵全体に継続ダメージ"}'),

('獣王レオ', '百獣の王として君臨する勇猛な戦士', 'avatar', 'epic', 'pets', '#FF8C00', 'assets/images/characters/beast_king.png', true,
 '{"hp": 180, "atk": 55, "def": 40, "speed": 35, "skill": "獣の本能: クリティカル率+30%"}'),

-- Legendary characters
('時空の守護者クロノス', '時間と空間を操る伝説の守護者', 'avatar', 'legendary', 'schedule', '#9400D3', 'assets/images/characters/chronos.png', true,
 '{"hp": 250, "atk": 70, "def": 60, "speed": 50, "skill": "時間停止: 3ターン無敵"}'),

('天使長ミカエル', '天界から降臨した最強の天使', 'avatar', 'legendary', 'star', '#FFFAFA', 'assets/images/characters/michael.png', true,
 '{"hp": 300, "atk": 80, "def": 70, "speed": 40, "skill": "天罰: 超強力な全体攻撃"}'),

('魔王ルシファー', '闇の力を極めし絶対的な支配者', 'avatar', 'legendary', 'whatshot', '#8B0000', 'assets/images/characters/lucifer.png', true,
 '{"hp": 280, "atk": 90, "def": 50, "speed": 45, "skill": "破滅の炎: 敵全体に大ダメージ+状態異常"}');

-- Add characters to gacha pools
-- Add to all pools with appropriate weights
INSERT INTO gacha_pool_items (pool_id, item_id, weight)
SELECT 
    gp.id,
    i.id,
    CASE i.rarity
        WHEN 'common' THEN 600  -- Characters are slightly rarer than equipment
        WHEN 'rare' THEN 200
        WHEN 'epic' THEN 30
        WHEN 'legendary' THEN 3
    END
FROM gacha_pools gp
CROSS JOIN items i
WHERE i.is_character = true
AND gp.name != 'レインボーガチャ';  -- Add to all pools except rainbow

-- Add only legendary characters to rainbow gacha
INSERT INTO gacha_pool_items (pool_id, item_id, weight)
SELECT 
    gp.id,
    i.id,
    100
FROM gacha_pools gp
CROSS JOIN items i
WHERE i.is_character = true
AND i.rarity = 'legendary'
AND gp.name = 'レインボーガチャ';

-- Function to set active companion character
CREATE OR REPLACE FUNCTION set_active_companion(
    p_owner_id UUID,
    p_character_item_id UUID
)
RETURNS JSONB AS $$
DECLARE
    v_collection_exists BOOLEAN;
    v_character_name TEXT;
BEGIN
    -- Check if character is in collection
    SELECT EXISTS(
        SELECT 1 FROM character_collection 
        WHERE owner_character_id = p_owner_id 
        AND collected_character_item_id = p_character_item_id
    ) INTO v_collection_exists;
    
    IF NOT v_collection_exists THEN
        RETURN jsonb_build_object(
            'success', false,
            'error', 'Character not in collection'
        );
    END IF;
    
    -- Deactivate all companions
    UPDATE character_collection
    SET is_active = false
    WHERE owner_character_id = p_owner_id;
    
    -- Activate selected companion
    UPDATE character_collection
    SET is_active = true
    WHERE owner_character_id = p_owner_id
    AND collected_character_item_id = p_character_item_id;
    
    -- Get character name
    SELECT name INTO v_character_name
    FROM items
    WHERE id = p_character_item_id;
    
    RETURN jsonb_build_object(
        'success', true,
        'character_name', v_character_name
    );
END;
$$ LANGUAGE plpgsql;