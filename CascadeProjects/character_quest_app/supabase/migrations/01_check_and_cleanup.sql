-- =============================================
-- 1. 現在のデータベース状態を確認
-- =============================================

-- 既存のテーブルを確認
SELECT 
    table_name,
    CASE 
        WHEN table_name LIKE '%gacha%' THEN 'Gacha System'
        WHEN table_name LIKE '%character%' THEN 'Character System'
        WHEN table_name LIKE '%crystal%' THEN 'Crystal System'
        WHEN table_name LIKE '%mentor%' THEN 'Mentor System'
        ELSE 'Other'
    END as category
FROM information_schema.tables 
WHERE table_schema = 'public' 
ORDER BY category, table_name;

-- 既存のENUM型を確認
SELECT DISTINCT typname 
FROM pg_type 
WHERE typtype = 'e' 
AND typnamespace = (SELECT oid FROM pg_namespace WHERE nspname = 'public');

-- 既存の関数を確認
SELECT proname 
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
ORDER BY proname;