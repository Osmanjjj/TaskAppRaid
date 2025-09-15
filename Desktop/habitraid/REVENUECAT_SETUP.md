# RevenueCat セットアップガイド

## 1. RevenueCatアカウントの作成
1. [RevenueCat](https://www.revenuecat.com/)にアクセス
2. アカウントを作成
3. 新規プロジェクト「HabitRaid」を作成

## 2. アプリの設定

### iOS設定
1. App Store Connect でアプリを作成
2. RevenueCat ダッシュボードで iOS アプリを追加
3. Bundle ID を入力: `com.yourcompany.habitraid`
4. App Store Connect の Shared Secret を取得して入力
5. API Key をコピー

### Android設定
1. Google Play Console でアプリを作成
2. RevenueCat ダッシュボードで Android アプリを追加
3. Package Name を入力: `com.yourcompany.habitraid`
4. Google Play Service Account の認証情報を設定
5. API Key をコピー

## 3. 商品の設定

### App Store Connect での商品作成
1. App Store Connect → アプリ → App内課金 → 管理
2. 以下の商品を作成：
   - `premium_monthly` - プレミアム月額 (¥500)
   - `premium_yearly` - プレミアム年額 (¥4,800)
   - `guild_premium` - ギルドプレミアム (¥300)
   - `battle_pass` - バトルパス (¥800)

### Google Play Console での商品作成
1. Google Play Console → 収益化 → 商品 → 定期購入
2. 同じ商品IDで商品を作成

### RevenueCat での商品設定
1. Products → Add Product
2. 各ストアの商品IDを紐付け
3. Entitlements を作成：
   - `premium` - プレミアム機能
   - `guild_master` - ギルド作成権限
   - `battle_pass` - バトルパス特典

## 4. コードの更新

### API Keyの設定
`lib/services/revenue_cat_service.dart` を編集：
```dart
static const String _apiKeyIOS = 'YOUR_IOS_API_KEY_HERE';
static const String _apiKeyAndroid = 'YOUR_ANDROID_API_KEY_HERE';
```

### main.dartの更新
```dart
import 'services/revenue_cat_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await dotenv.load(fileName: ".env");
  
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  
  // RevenueCat初期化
  await RevenueCatService.initialize();
  
  runApp(const MyApp());
}
```

## 5. iOS設定

### Info.plist
```xml
<key>SKAdNetworkItems</key>
<array>
  <dict>
    <key>SKAdNetworkIdentifier</key>
    <string>v79kvwwj4g.skadnetwork</string>
  </dict>
  <dict>
    <key>SKAdNetworkIdentifier</key>
    <string>44jx6755aq.skadnetwork</string>
  </dict>
</array>
```

### Capabilities
Xcode で以下を有効化：
- In-App Purchase
- Push Notifications (オプション)

## 6. Android設定

### AndroidManifest.xml
```xml
<uses-permission android:name="com.android.vending.BILLING" />
<uses-permission android:name="android.permission.INTERNET" />
```

### ProGuard Rules (もしProGuardを使用する場合)
```
-keep class com.revenuecat.purchases.** { *; }
```

## 7. Supabaseデータベース更新

```sql
-- プレミアム結晶付与関数
CREATE OR REPLACE FUNCTION add_premium_crystals(
  p_user_id UUID,
  p_rainbow_crystals INTEGER DEFAULT 0
)
RETURNS VOID AS $$
BEGIN
  UPDATE crystal_inventory
  SET 
    rainbow_crystals = rainbow_crystals + p_rainbow_crystals,
    updated_at = NOW()
  WHERE user_id = p_user_id;
END;
$$ LANGUAGE plpgsql;

-- ユーザーテーブルにプレミアムフラグを追加
ALTER TABLE users ADD COLUMN IF NOT EXISTS is_premium BOOLEAN DEFAULT FALSE;
```

## 8. テスト

### サンドボックステスト (iOS)
1. App Store Connect → ユーザーとアクセス → Sandboxテスター
2. テストアカウントを作成
3. デバイスの設定でサンドボックスアカウントでログイン
4. アプリでテスト購入

### テスト購入 (Android)
1. Google Play Console → 設定 → ライセンステスト
2. テスターのメールアドレスを追加
3. アプリをInternal Testingにアップロード
4. テスターを招待してテスト

## 9. 本番リリース前チェックリスト

- [ ] API Keyが正しく設定されている
- [ ] 全ての商品がストアで承認されている
- [ ] RevenueCatで商品が正しく紐付けられている
- [ ] サブスクリプションの復元機能が動作する
- [ ] 解約フローが正しく案内されている
- [ ] プライバシーポリシーと利用規約へのリンクがある
- [ ] App Store/Google Playのスクリーンショットに課金情報を含める

## トラブルシューティング

### 商品が表示されない
- ストアでの商品承認を確認
- Bundle ID/Package Nameが一致しているか確認
- RevenueCatのAPI Keyが正しいか確認

### 購入が失敗する
- サンドボックス/テスト環境の設定を確認
- デバイスがストアにログインしているか確認
- インターネット接続を確認

### 復元が動作しない
- 同じストアアカウントでログインしているか確認
- RevenueCatのユーザーIDが一致しているか確認