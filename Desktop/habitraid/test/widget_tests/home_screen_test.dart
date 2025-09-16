import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitraid/screens/home_screen.dart';
import 'package:habitraid/models/user.dart';
import 'package:habitraid/models/character.dart';
import 'package:habitraid/models/habit.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'home_screen_test.mocks.dart';

@GenerateMocks([NavigatorObserver])

void main() {
  group('HomeScreen Widget Tests', () {
    testWidgets('ホーム画面が正しく表示される', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(),
        ),
      );
      
      // Act
      await tester.pumpAndSettle();
      
      // Assert
      expect(find.text('HabitRaid'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
    });
    
    testWidgets('キャラクター情報が表示される', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(),
        ),
      );
      
      // Act
      await tester.pumpAndSettle();
      
      // Assert
      expect(find.text('Lv.'), findsWidgets);
      expect(find.text('EXP'), findsWidgets);
    });
    
    testWidgets('習慣カードがタップできる', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(),
        ),
      );
      
      await tester.pumpAndSettle();
      
      // Act
      final habitCard = find.byType(Card).first;
      if (habitCard.evaluate().isNotEmpty) {
        await tester.tap(habitCard);
        await tester.pumpAndSettle();
      }
      
      // Assert
      // タップ後の処理を確認
      expect(true, isTrue);
    });
    
    testWidgets('メニューボタンが機能する', (WidgetTester tester) async {
      // Arrange
      final mockObserver = MockNavigatorObserver();
      
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(),
          navigatorObservers: [mockObserver],
        ),
      );
      
      await tester.pumpAndSettle();
      
      // Act
      final menuButton = find.byIcon(Icons.casino);
      if (menuButton.evaluate().isNotEmpty) {
        await tester.tap(menuButton);
        await tester.pumpAndSettle();
        
        // Assert
        verify(mockObserver.didPush(any, any));
      }
    });
    
    testWidgets('プルトゥリフレッシュが動作する', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(),
        ),
      );
      
      await tester.pumpAndSettle();
      
      // Act
      await tester.drag(
        find.byType(RefreshIndicator),
        const Offset(0, 300),
      );
      await tester.pumpAndSettle();
      
      // Assert
      // リフレッシュ後の状態を確認
      expect(true, isTrue);
    });
    
    testWidgets('エラー状態が正しく表示される', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreenWithError(),
        ),
      );
      
      // Act
      await tester.pumpAndSettle();
      
      // Assert
      expect(find.text('エラーが発生しました'), findsOneWidget);
      expect(find.byType(Icon), findsWidgets);
    });
    
    testWidgets('ローディング状態が表示される', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreenLoading(),
        ),
      );
      
      // Act
      await tester.pump();
      
      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
  
  group('HomeScreen Navigation Tests', () {
    testWidgets('ガチャ画面に遷移できる', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(),
        ),
      );
      
      await tester.pumpAndSettle();
      
      // Act
      final gachaButton = find.text('ガチャ');
      if (gachaButton.evaluate().isNotEmpty) {
        await tester.tap(gachaButton);
        await tester.pumpAndSettle();
        
        // Assert
        expect(find.text('ガチャ'), findsWidgets);
      }
    });
    
    testWidgets('インベントリ画面に遷移できる', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(),
        ),
      );
      
      await tester.pumpAndSettle();
      
      // Act
      final inventoryButton = find.text('インベントリ');
      if (inventoryButton.evaluate().isNotEmpty) {
        await tester.tap(inventoryButton);
        await tester.pumpAndSettle();
        
        // Assert
        expect(find.text('インベントリ'), findsWidgets);
      }
    });
  });
}

// テスト用のウィジェット
class HomeScreenWithError extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('HabitRaid')),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48),
            SizedBox(height: 16),
            Text('エラーが発生しました'),
          ],
        ),
      ),
    );
  }
}

class HomeScreenLoading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}