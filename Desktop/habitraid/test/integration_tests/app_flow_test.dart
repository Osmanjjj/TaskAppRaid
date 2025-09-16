import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:habitraid/main.dart' as app;
import 'package:flutter/material.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  
  group('App Integration Tests', () {
    testWidgets('ログインから習慣完了までのフロー', (WidgetTester tester) async {
      // アプリを起動
      app.main();
      await tester.pumpAndSettle();
      
      // ログイン画面の確認
      expect(find.text('ログイン'), findsOneWidget);
      
      // テストユーザーでログイン
      await _performLogin(tester, 'test@example.com', 'password123');
      
      // ホーム画面の確認
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.text('HabitRaid'), findsWidgets);
      
      // 習慣を追加
      await _addNewHabit(tester, 'テスト習慣', 'テスト説明');
      
      // 習慣を完了
      await _completeHabit(tester, 'テスト習慣');
      
      // 経験値が増加したことを確認
      expect(find.textContaining('EXP'), findsWidgets);
    });
    
    testWidgets('ガチャ機能のテスト', (WidgetTester tester) async {
      // アプリを起動
      app.main();
      await tester.pumpAndSettle();
      
      // ログイン
      await _performLogin(tester, 'test@example.com', 'password123');
      await tester.pumpAndSettle(const Duration(seconds: 2));
      
      // ガチャ画面へ移動
      await _navigateToGacha(tester);
      
      // ガチャを実行
      await _performGacha(tester);
      
      // 結果が表示されることを確認
      expect(find.textContaining('獲得'), findsWidgets);
    });
    
    testWidgets('フレンド機能のテスト', (WidgetTester tester) async {
      // アプリを起動
      app.main();
      await tester.pumpAndSettle();
      
      // ログイン
      await _performLogin(tester, 'test@example.com', 'password123');
      await tester.pumpAndSettle(const Duration(seconds: 2));
      
      // フレンド画面へ移動
      await _navigateToFriends(tester);
      
      // フレンドコードを確認
      expect(find.text('フレンドコード'), findsWidgets);
      
      // フレンドを追加
      await _addFriend(tester, 'TESTCODE');
    });
    
    testWidgets('レイドバトル参加テスト', (WidgetTester tester) async {
      // アプリを起動
      app.main();
      await tester.pumpAndSettle();
      
      // ログイン
      await _performLogin(tester, 'test@example.com', 'password123');
      await tester.pumpAndSettle(const Duration(seconds: 2));
      
      // レイド画面へ移動
      await _navigateToRaid(tester);
      
      // レイドに参加
      await _participateInRaid(tester);
      
      // ダメージが与えられたことを確認
      expect(find.textContaining('ダメージ'), findsWidgets);
    });
  });
  
  group('エラーハンドリングテスト', () {
    testWidgets('ネットワークエラー時の表示', (WidgetTester tester) async {
      // アプリを起動
      app.main();
      await tester.pumpAndSettle();
      
      // ネットワークを切断（シミュレート）
      // 実際のテストでは、ネットワーク状態をモックする必要がある
      
      // ログインを試みる
      await _performLogin(tester, 'test@example.com', 'password123');
      
      // エラーメッセージが表示されることを確認
      expect(find.textContaining('ネットワーク'), findsWidgets);
    });
    
    testWidgets('無効な入力のバリデーション', (WidgetTester tester) async {
      // アプリを起動
      app.main();
      await tester.pumpAndSettle();
      
      // 空のメールアドレスでログインを試みる
      await _performLogin(tester, '', 'password123');
      
      // エラーメッセージが表示されることを確認
      expect(find.text('メールアドレスを入力してください'), findsOneWidget);
    });
  });
}

// ヘルパー関数

Future<void> _performLogin(
  WidgetTester tester,
  String email,
  String password,
) async {
  // メールアドレスを入力
  final emailField = find.byType(TextField).first;
  await tester.enterText(emailField, email);
  
  // パスワードを入力
  final passwordField = find.byType(TextField).last;
  await tester.enterText(passwordField, password);
  
  // ログインボタンをタップ
  final loginButton = find.widgetWithText(ElevatedButton, 'ログイン');
  await tester.tap(loginButton);
  await tester.pumpAndSettle();
}

Future<void> _addNewHabit(
  WidgetTester tester,
  String title,
  String description,
) async {
  // 習慣追加ボタンをタップ
  final addButton = find.byIcon(Icons.add);
  await tester.tap(addButton);
  await tester.pumpAndSettle();
  
  // タイトルを入力
  final titleField = find.byType(TextField).first;
  await tester.enterText(titleField, title);
  
  // 説明を入力
  final descField = find.byType(TextField).last;
  await tester.enterText(descField, description);
  
  // 保存ボタンをタップ
  final saveButton = find.widgetWithText(ElevatedButton, '保存');
  await tester.tap(saveButton);
  await tester.pumpAndSettle();
}

Future<void> _completeHabit(WidgetTester tester, String habitTitle) async {
  // 習慣カードを探す
  final habitCard = find.ancestor(
    of: find.text(habitTitle),
    matching: find.byType(Card),
  );
  
  // 完了ボタンをタップ
  final completeButton = find.descendant(
    of: habitCard,
    matching: find.byIcon(Icons.check_circle_outline),
  );
  await tester.tap(completeButton);
  await tester.pumpAndSettle();
}

Future<void> _navigateToGacha(WidgetTester tester) async {
  final gachaButton = find.text('ガチャ');
  await tester.tap(gachaButton);
  await tester.pumpAndSettle();
}

Future<void> _performGacha(WidgetTester tester) async {
  final pullButton = find.widgetWithText(ElevatedButton, 'ガチャを引く');
  if (pullButton.evaluate().isNotEmpty) {
    await tester.tap(pullButton);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  }
}

Future<void> _navigateToFriends(WidgetTester tester) async {
  final friendsButton = find.text('フレンド');
  if (friendsButton.evaluate().isNotEmpty) {
    await tester.tap(friendsButton);
    await tester.pumpAndSettle();
  }
}

Future<void> _addFriend(WidgetTester tester, String friendCode) async {
  // フレンド追加ボタンをタップ
  final addButton = find.byIcon(Icons.person_add);
  if (addButton.evaluate().isNotEmpty) {
    await tester.tap(addButton);
    await tester.pumpAndSettle();
    
    // フレンドコードを入力
    final codeField = find.byType(TextField);
    await tester.enterText(codeField, friendCode);
    
    // 送信ボタンをタップ
    final sendButton = find.widgetWithText(FilledButton, '送信');
    await tester.tap(sendButton);
    await tester.pumpAndSettle();
  }
}

Future<void> _navigateToRaid(WidgetTester tester) async {
  final raidButton = find.text('レイドバトル');
  if (raidButton.evaluate().isNotEmpty) {
    await tester.tap(raidButton);
    await tester.pumpAndSettle();
  }
}

Future<void> _participateInRaid(WidgetTester tester) async {
  final attackButton = find.text('攻撃');
  if (attackButton.evaluate().isNotEmpty) {
    await tester.tap(attackButton);
    await tester.pumpAndSettle();
  }
}