# 📱 HabitRaid リリースチェックリスト

## 🚀 Phase 1: 開発完了確認

### ✅ 機能実装
- [x] 習慣レイドバトルシステム
- [x] 習慣の結晶システム
- [x] ギルドクエストシステム
- [x] スタミナシステム
- [x] メンターシステム
- [x] AIコーチ連携
- [x] バトルパス
- [x] 企業プラン
- [x] Fitbit/Apple Health連携
- [x] 季節イベントシステム
- [x] 位置情報イベント

### ✅ テスト
- [ ] 単体テスト実行
- [ ] 統合テスト実行
- [ ] UIテスト実行
- [ ] 実機テスト（iPhone）
- [ ] 実機テスト（iPad）
- [ ] パフォーマンステスト
- [ ] メモリリークチェック

## 🔧 Phase 2: プロダクション環境設定

### Supabase本番環境
```bash
# .env.production
SUPABASE_URL=https://YOUR_PROJECT.supabase.co
SUPABASE_ANON_KEY=YOUR_PRODUCTION_ANON_KEY
```

### 設定項目
- [ ] Supabase本番プロジェクト作成
- [ ] データベーススキーマのマイグレーション
- [ ] RLS（Row Level Security）ポリシー設定
- [ ] バックアップ設定
- [ ] 監視アラート設定

### RevenueCat設定
- [ ] 本番用App作成
- [ ] Product設定（プレミアム、バトルパス）
- [ ] App Store Connect連携
- [ ] Webhook設定

## 📝 Phase 3: App Store準備

### Apple Developer Program
- [ ] Apple Developer Program登録（$99/年）
- [ ] App ID作成
- [ ] Provisioning Profile作成
- [ ] Push通知証明書作成

### App Store Connect設定
- [ ] アプリ作成
- [ ] 基本情報入力
- [ ] 価格設定（無料 + App内課金）
- [ ] App内課金アイテム登録

### メタデータ
- [x] アプリ名: HabitRaid - 習慣クエスト
- [x] サブタイトル作成
- [x] 説明文作成
- [x] キーワード設定
- [x] カテゴリ選択
- [ ] アプリアイコン（1024x1024）
- [ ] スクリーンショット作成

### 法的要件
- [x] プライバシーポリシー作成
- [x] 利用規約作成
- [ ] 年齢制限設定（4+）
- [ ] 輸出コンプライアンス

## 🔐 Phase 4: アプリ署名

### iOS署名設定
```bash
# Xcodeで設定
1. Runner.xcworkspace を開く
2. Signing & Capabilities タブ
3. Team を選択
4. Bundle Identifier を設定
5. Automatically manage signing をON
```

### ビルド設定
- [ ] Release設定確認
- [ ] バージョン番号設定（1.0.0）
- [ ] ビルド番号設定（1）

## 📦 Phase 5: ビルドとアップロード

### リリースビルド作成
```bash
# クリーンビルド
flutter clean
flutter pub get

# iOS用ビルド
flutter build ios --release

# Xcodeでアーカイブ
1. Product > Archive
2. Distribute App
3. App Store Connect
4. Upload
```

### TestFlight設定
- [ ] 内部テスター追加
- [ ] 外部テスター招待
- [ ] テストノート作成
- [ ] ベータテスト実施（2週間）

## 📊 Phase 6: マーケティング準備

### プレスリリース
- [ ] プレスリリース作成
- [ ] メディアキット作成
- [ ] プロモーション動画作成

### SNS戦略
- [ ] Twitter/X アカウント作成
- [ ] Discord サーバー設置
- [ ] ローンチ告知投稿準備
- [ ] インフルエンサー連携

### Webサイト
- [ ] ランディングページ作成
- [ ] FAQ ページ作成
- [ ] サポートページ作成

## ✅ Phase 7: 最終チェック

### 品質保証
- [ ] クラッシュフリー率確認（99%以上）
- [ ] 全機能動作確認
- [ ] 課金フロー確認
- [ ] データ同期確認

### コンプライアンス
- [ ] GDPR対応確認
- [ ] COPPA対応確認
- [ ] 各国法規制確認

## 🎉 Phase 8: リリース

### App Store提出
- [ ] レビュー用メモ作成
- [ ] デモアカウント提供
- [ ] レビュー提出
- [ ] レビュー対応（通常2-7日）

### リリース日設定
- [ ] リリース日時設定
- [ ] タイムゾーン確認
- [ ] 段階的リリース設定

## 📈 Phase 9: リリース後

### 初日対応
- [ ] サーバー監視
- [ ] クラッシュレポート確認
- [ ] ユーザーフィードバック収集
- [ ] 緊急修正準備

### KPI監視
- [ ] ダウンロード数
- [ ] DAU/MAU
- [ ] 継続率
- [ ] 課金率
- [ ] レビュー評価

### アップデート計画
- [ ] v1.0.1 バグ修正（1週間後）
- [ ] v1.1.0 機能追加（1ヶ月後）
- [ ] v2.0.0 大型アップデート（3ヶ月後）

## 📞 サポート体制

### カスタマーサポート
- [ ] サポートメール設定
- [ ] FAQ更新
- [ ] 自動返信設定
- [ ] エスカレーション体制

### コミュニティ管理
- [ ] Discord モデレーター配置
- [ ] コミュニティガイドライン
- [ ] イベント企画

## 💰 収益目標

### 初月目標
- MAU: 1,000人
- 課金率: 5%
- 月間収益: 5万円

### 3ヶ月目標
- MAU: 5,000人
- 課金率: 8%
- 月間収益: 40万円

### 6ヶ月目標
- MAU: 10,000人
- 課金率: 10%
- 月間収益: 100万円

---

## 🔗 重要リンク

- [App Store Connect](https://appstoreconnect.apple.com)
- [Apple Developer](https://developer.apple.com)
- [Supabase Dashboard](https://app.supabase.io)
- [RevenueCat Dashboard](https://app.revenuecat.com)
- [Discord Admin](https://discord.com)

## 📅 タイムライン

```
2025年9月23日: 開発完了 ✅
2025年9月24日: TestFlight開始
2025年10月7日: App Store提出
2025年10月14日: リリース予定
```

---

*最終更新: 2025年9月23日*
*ステータス: プロダクション環境設定中*