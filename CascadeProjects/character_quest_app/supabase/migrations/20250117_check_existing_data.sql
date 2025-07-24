-- 既存のデータを確認
SELECT 'gacha_pools' as table_name, COUNT(*) as count FROM public.gacha_pools
UNION ALL
SELECT 'items', COUNT(*) FROM public.items
UNION ALL
SELECT 'gacha_pool_items', COUNT(*) FROM public.gacha_pool_items;

-- ガチャプールの詳細を確認
SELECT * FROM public.gacha_pools;

-- 同じ名前のガチャプールが複数あるか確認
SELECT name, COUNT(*) as count 
FROM public.gacha_pools 
GROUP BY name 
HAVING COUNT(*) > 1;