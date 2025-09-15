#!/usr/bin/env python3
"""
バトルポイントシステムのセットアップ
"""

import psycopg2

# データベース接続情報
DB_HOST = "db.balvsjizjdqemriufqog.supabase.co"
DB_NAME = "postgres"
DB_USER = "postgres"
DB_PASSWORD = "@kuromoto0715"
DB_PORT = 6543

def setup_battle_system():
    """バトルシステムをセットアップ"""
    conn = None
    cursor = None
    
    try:
        print("📡 データベースに接続中...")
        conn = psycopg2.connect(
            host=DB_HOST,
            database=DB_NAME,
            user=DB_USER,
            password=DB_PASSWORD,
            port=DB_PORT
        )
        conn.autocommit = False
        cursor = conn.cursor()
        print("✅ 接続成功")
        
        # 1. usersテーブルにbattle_points_usedカラムを追加
        print("\n🔧 usersテーブルを更新...")
        cursor.execute("""
            ALTER TABLE users 
            ADD COLUMN IF NOT EXISTS battle_points_used INTEGER DEFAULT 0
        """)
        print("  ✅ battle_points_usedカラム追加")
        
        # 2. raid_bossesテーブルを作成
        print("\n🔧 raid_bossesテーブルを作成...")
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS raid_bosses (
                id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
                name TEXT NOT NULL,
                description TEXT,
                max_hp INTEGER NOT NULL,
                current_hp INTEGER NOT NULL,
                image_url TEXT,
                reward_points INTEGER DEFAULT 0,
                reward_crystals INTEGER DEFAULT 0,
                is_active BOOLEAN DEFAULT true,
                defeated BOOLEAN DEFAULT false,
                defeated_at TIMESTAMP WITH TIME ZONE,
                created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
                updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
            )
        """)
        print("  ✅ raid_bossesテーブル作成完了")
        
        # 3. raid_attacksテーブルを作成
        print("\n🔧 raid_attacksテーブルを作成...")
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS raid_attacks (
                id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
                user_id UUID REFERENCES users(id) ON DELETE CASCADE,
                boss_id UUID REFERENCES raid_bosses(id) ON DELETE CASCADE,
                damage INTEGER NOT NULL,
                bp_used INTEGER NOT NULL,
                attacked_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
                created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
            )
        """)
        print("  ✅ raid_attacksテーブル作成完了")
        
        # Commit the table creation first
        conn.commit()
        
        # 4. インデックスを追加（別トランザクションで）
        print("\n🔧 インデックスを追加...")
        try:
            cursor.execute("CREATE INDEX IF NOT EXISTS idx_raid_attacks_user_id ON raid_attacks(user_id)")
            cursor.execute("CREATE INDEX IF NOT EXISTS idx_raid_attacks_boss_id ON raid_attacks(boss_id)")
            cursor.execute("CREATE INDEX IF NOT EXISTS idx_raid_bosses_active ON raid_bosses(is_active)")
            conn.commit()
            print("  ✅ インデックス追加完了")
        except Exception as e:
            print(f"  ⚠️ インデックス追加時の警告（無視可能）: {e}")
            conn.rollback()
            # Continue even if index creation fails
        
        # 5. サンプルレイドボスを追加
        print("\n📝 サンプルレイドボスを追加...")
        cursor.execute("""
            INSERT INTO raid_bosses (name, description, max_hp, current_hp, reward_points, reward_crystals)
            VALUES 
                ('スライムキング', '巨大なスライムの王。習慣の力で倒そう！', 1000, 1000, 100, 10),
                ('ドラゴン', '炎を吐く恐ろしいドラゴン。', 5000, 5000, 500, 50)
            ON CONFLICT DO NOTHING
        """)
        print("  ✅ サンプルボス追加完了")
        
        # 6. RLSポリシーを設定
        print("\n🔒 RLSポリシーを設定...")
        cursor.execute("ALTER TABLE raid_bosses ENABLE ROW LEVEL SECURITY")
        cursor.execute("ALTER TABLE raid_attacks ENABLE ROW LEVEL SECURITY")
        
        # ポリシーを作成（存在しない場合のみ）
        cursor.execute("""
            DO $$ 
            BEGIN
                IF NOT EXISTS (
                    SELECT 1 FROM pg_policies 
                    WHERE tablename = 'raid_bosses' 
                    AND policyname = 'Everyone can view raid bosses'
                ) THEN
                    CREATE POLICY "Everyone can view raid bosses" 
                    ON raid_bosses FOR SELECT 
                    USING (true);
                END IF;
            END $$;
        """)
        
        cursor.execute("""
            DO $$ 
            BEGIN
                IF NOT EXISTS (
                    SELECT 1 FROM pg_policies 
                    WHERE tablename = 'raid_attacks' 
                    AND policyname = 'Users can attack raid bosses'
                ) THEN
                    CREATE POLICY "Users can attack raid bosses" 
                    ON raid_attacks FOR INSERT 
                    WITH CHECK (auth.uid() = user_id);
                END IF;
            END $$;
        """)
        
        cursor.execute("""
            DO $$ 
            BEGIN
                IF NOT EXISTS (
                    SELECT 1 FROM pg_policies 
                    WHERE tablename = 'raid_attacks' 
                    AND policyname = 'Everyone can view raid attacks'
                ) THEN
                    CREATE POLICY "Everyone can view raid attacks" 
                    ON raid_attacks FOR SELECT 
                    USING (true);
                END IF;
            END $$;
        """)
        print("  ✅ RLSポリシー設定完了")
        
        # コミット
        conn.commit()
        print("\n✅ バトルシステムのセットアップが完了しました！")
        return True
        
    except Exception as e:
        print(f"\n❌ エラー: {e}")
        if conn:
            conn.rollback()
        return False
        
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()

if __name__ == "__main__":
    print("=" * 50)
    print("バトルポイントシステムセットアップ")
    print("=" * 50)
    setup_battle_system()