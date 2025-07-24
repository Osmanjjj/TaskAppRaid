-- アイテムデータのみを挿入（ガチャプールは既に存在）

-- まず既存のアイテムをクリア
TRUNCATE TABLE public.gacha_pool_items CASCADE;
TRUNCATE TABLE public.items CASCADE;

-- Insert sample items (equipment)
INSERT INTO public.items (name, description, item_type, rarity, icon, color, is_character, effects) VALUES
('木の剣', '初心者用の基本的な剣', 'avatar', 'common', 'sports_martial_arts', '#8B4513', false, '{"attack": 5}'),
('鉄の剣', '一般的な鉄製の剣', 'avatar', 'common', 'sports_martial_arts', '#A0A0A0', false, '{"attack": 10}'),
('魔法の杖', '魔力を増幅する杖', 'avatar', 'rare', 'auto_fix_high', '#9F7AEA', false, '{"magic": 15}'),
('竜の盾', '竜の鱗で作られた盾', 'avatar', 'epic', 'shield', '#E53E3E', false, '{"defense": 20}'),
('英雄の兜', '伝説の英雄が身に着けていた兜', 'decoration', 'legendary', 'flash_on', '#ECC94B', false, '{"defense": 15, "attack": 10}');

-- Insert sample characters
INSERT INTO public.items (name, description, item_type, rarity, icon, color, is_character, character_stats) VALUES
('剣士アレン', '勇敢な若き剣士', 'avatar', 'common', 'person', '#4299E1', true, '{"health": 100, "attack": 25, "defense": 20, "class": "warrior"}'),
('魔法使いミラ', '神秘的な魔法使い', 'avatar', 'rare', 'auto_fix_high', '#9F7AEA', true, '{"health": 80, "attack": 35, "defense": 15, "class": "mage"}'),
('盗賊シャドウ', '影に潜む盗賊', 'avatar', 'rare', 'visibility_off', '#2D3748', true, '{"health": 90, "attack": 30, "defense": 20, "class": "rogue"}'),
('聖職者ルナ', '慈悲深い聖職者', 'avatar', 'epic', 'favorite', '#48BB78', true, '{"health": 100, "attack": 20, "defense": 25, "class": "healer"}'),
('竜騎士レオン', '竜と共に戦う騎士', 'avatar', 'legendary', 'whatshot', '#E53E3E', true, '{"health": 150, "attack": 40, "defense": 35, "class": "dragon_knight"}');

-- Add more variety items
INSERT INTO public.items (name, description, item_type, rarity, icon, color, is_character, effects) VALUES
('風の指輪', '素早さを増す指輪', 'decoration', 'rare', 'radio_button_unchecked', '#38B2AC', false, '{"speed": 10}'),
('力の腕輪', '攻撃力を上げる腕輪', 'decoration', 'common', 'radio_button_unchecked', '#E53E3E', false, '{"attack": 8}'),
('守りのお守り', '防御力を高めるお守り', 'effect', 'rare', 'star', '#4299E1', false, '{"defense": 12}'),
('回復の薬', '体力を回復する薬', 'effect', 'common', 'local_hospital', '#48BB78', false, '{"heal": 50}'),
('経験値ブースト', '経験値獲得量が増える', 'effect', 'epic', 'trending_up', '#ECC94B', false, '{"exp_boost": 1.5}');

-- Add more characters
INSERT INTO public.items (name, description, item_type, rarity, icon, color, is_character, character_stats) VALUES
('弓使いエマ', '百発百中の弓使い', 'avatar', 'common', 'directions_walk', '#38B2AC', true, '{"health": 85, "attack": 28, "defense": 18, "class": "archer"}'),
('戦士ガルド', '屈強な戦士', 'avatar', 'common', 'sports_martial_arts', '#E53E3E', true, '{"health": 120, "attack": 22, "defense": 28, "class": "warrior"}'),
('魔導士セレナ', '氷の魔法を操る', 'avatar', 'epic', 'ac_unit', '#60A5FA', true, '{"health": 75, "attack": 40, "defense": 12, "class": "ice_mage"}'),
('暗殺者ナイト', '闇に生きる暗殺者', 'avatar', 'epic', 'visibility_off', '#1A202C', true, '{"health": 85, "attack": 45, "defense": 10, "class": "assassin"}'),
('賢者マーリン', '古の知識を持つ賢者', 'avatar', 'legendary', 'psychology', '#7C3AED', true, '{"health": 90, "attack": 50, "defense": 30, "class": "sage"}'),
('天使セラフィム', '天界の戦士', 'avatar', 'legendary', 'flight', '#FEF3C7', true, '{"health": 130, "attack": 45, "defense": 40, "class": "angel"}');