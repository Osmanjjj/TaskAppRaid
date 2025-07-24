-- Clean up only gacha-related tables (keep types)
DROP TABLE IF EXISTS gacha_history CASCADE;
DROP TABLE IF EXISTS gacha_pool_items CASCADE;
DROP TABLE IF EXISTS character_inventory CASCADE;
DROP TABLE IF EXISTS gacha_pools CASCADE;
DROP TABLE IF EXISTS items CASCADE;