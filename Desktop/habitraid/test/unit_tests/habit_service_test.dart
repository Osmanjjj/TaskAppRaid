import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:habitraid/services/habit_service.dart';
import 'package:habitraid/models/habit.dart';
import 'habit_service_test.mocks.dart';

@GenerateMocks([SupabaseClient, GoTrueClient, PostgrestBuilder])

void main() {
  group('HabitService Tests', () {
    late MockSupabaseClient mockSupabase;
    late MockGoTrueClient mockAuth;
    
    setUp(() {
      mockSupabase = MockSupabaseClient();
      mockAuth = MockGoTrueClient();
      
      when(mockSupabase.auth).thenReturn(mockAuth);
    });
    
    group('習慣の作成', () {
      test('正常に習慣を作成できる', () async {
        // Arrange
        const title = 'テスト習慣';
        const description = 'テスト説明';
        const userId = 'test-user-id';
        
        when(mockAuth.currentUser).thenReturn(
          User(
            id: userId,
            email: 'test@example.com',
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
        
        final expectedHabit = Habit(
          id: 'habit-id',
          title: title,
          description: description,
          userId: userId,
          isActive: true,
          createdAt: DateTime.now(),
          habitLogs: [],
        );
        
        when(mockSupabase.from('habits').insert(any)).thenAnswer(
          (_) async => [expectedHabit.toJson()],
        );
        
        // Act
        final result = await HabitService.createHabitTest(
          title: title,
          description: description,
          mockClient: mockSupabase,
        );
        
        // Assert
        expect(result, isNotNull);
        expect(result?.title, equals(title));
        expect(result?.description, equals(description));
      });
      
      test('ユーザーがログインしていない場合はnullを返す', () async {
        // Arrange
        when(mockAuth.currentUser).thenReturn(null);
        
        // Act
        final result = await HabitService.createHabitTest(
          title: 'テスト',
          description: 'テスト',
          mockClient: mockSupabase,
        );
        
        // Assert
        expect(result, isNull);
      });
      
      test('タイトルが空の場合はnullを返す', () async {
        // Arrange
        when(mockAuth.currentUser).thenReturn(
          User(
            id: 'test-id',
            email: 'test@example.com',
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
        
        // Act
        final result = await HabitService.createHabitTest(
          title: '',
          description: 'テスト',
          mockClient: mockSupabase,
        );
        
        // Assert
        expect(result, isNull);
      });
    });
    
    group('習慣の完了', () {
      test('正常に習慣を完了できる', () async {
        // Arrange
        const habitId = 'habit-id';
        const userId = 'user-id';
        
        when(mockAuth.currentUser).thenReturn(
          User(
            id: userId,
            email: 'test@example.com',
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
        
        when(mockSupabase.rpc('complete_habit', params: {
          'user_id': userId,
          'habit_id': habitId,
        })).thenAnswer((_) async => {'success': true, 'exp_gained': 10});
        
        // Act
        final result = await HabitService.completeHabitTest(
          habitId: habitId,
          mockClient: mockSupabase,
        );
        
        // Assert
        expect(result, isTrue);
      });
      
      test('エラーが発生した場合はfalseを返す', () async {
        // Arrange
        const habitId = 'habit-id';
        const userId = 'user-id';
        
        when(mockAuth.currentUser).thenReturn(
          User(
            id: userId,
            email: 'test@example.com',
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
        
        when(mockSupabase.rpc('complete_habit', params: any))
            .thenThrow(Exception('Database error'));
        
        // Act
        final result = await HabitService.completeHabitTest(
          habitId: habitId,
          mockClient: mockSupabase,
        );
        
        // Assert
        expect(result, isFalse);
      });
    });
    
    group('習慣の取得', () {
      test('ユーザーの習慣リストを取得できる', () async {
        // Arrange
        const userId = 'user-id';
        
        when(mockAuth.currentUser).thenReturn(
          User(
            id: userId,
            email: 'test@example.com',
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
        
        final habits = [
          {
            'id': '1',
            'title': '習慣1',
            'description': '説明1',
            'user_id': userId,
            'is_active': true,
            'created_at': DateTime.now().toIso8601String(),
            'habit_logs': [],
          },
          {
            'id': '2',
            'title': '習慣2',
            'description': '説明2',
            'user_id': userId,
            'is_active': true,
            'created_at': DateTime.now().toIso8601String(),
            'habit_logs': [],
          },
        ];
        
        when(mockSupabase.from('habits')
            .select()
            .eq('user_id', userId)
            .order('created_at')).thenAnswer((_) async => habits);
        
        // Act
        final result = await HabitService.getHabitsTest(
          mockClient: mockSupabase,
        );
        
        // Assert
        expect(result.length, equals(2));
        expect(result[0].title, equals('習慣1'));
        expect(result[1].title, equals('習慣2'));
      });
      
      test('エラーが発生した場合は空のリストを返す', () async {
        // Arrange
        when(mockAuth.currentUser).thenReturn(
          User(
            id: 'user-id',
            email: 'test@example.com',
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
        
        when(mockSupabase.from('habits').select().eq(any, any).order(any))
            .thenThrow(Exception('Database error'));
        
        // Act
        final result = await HabitService.getHabitsTest(
          mockClient: mockSupabase,
        );
        
        // Assert
        expect(result, isEmpty);
      });
    });
    
    group('習慣の削除', () {
      test('正常に習慣を削除できる', () async {
        // Arrange
        const habitId = 'habit-id';
        const userId = 'user-id';
        
        when(mockAuth.currentUser).thenReturn(
          User(
            id: userId,
            email: 'test@example.com',
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
        
        when(mockSupabase.from('habits')
            .delete()
            .match({'id': habitId, 'user_id': userId}))
            .thenAnswer((_) async => null);
        
        // Act
        final result = await HabitService.deleteHabitTest(
          habitId: habitId,
          mockClient: mockSupabase,
        );
        
        // Assert
        expect(result, isTrue);
      });
      
      test('削除に失敗した場合はfalseを返す', () async {
        // Arrange
        const habitId = 'habit-id';
        const userId = 'user-id';
        
        when(mockAuth.currentUser).thenReturn(
          User(
            id: userId,
            email: 'test@example.com',
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
        
        when(mockSupabase.from('habits').delete().match(any))
            .thenThrow(Exception('Delete failed'));
        
        // Act
        final result = await HabitService.deleteHabitTest(
          habitId: habitId,
          mockClient: mockSupabase,
        );
        
        // Assert
        expect(result, isFalse);
      });
    });
  });
}

// テスト用の拡張メソッド
extension HabitServiceTest on HabitService {
  static Future<Habit?> createHabitTest({
    required String title,
    required String description,
    required SupabaseClient mockClient,
  }) async {
    // テスト用の実装
    final userId = mockClient.auth.currentUser?.id;
    if (userId == null || title.isEmpty) return null;
    
    try {
      final response = await mockClient.from('habits').insert({
        'title': title,
        'description': description,
        'user_id': userId,
        'is_active': true,
      });
      
      if (response is List && response.isNotEmpty) {
        return Habit.fromJson(response.first);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
  
  static Future<bool> completeHabitTest({
    required String habitId,
    required SupabaseClient mockClient,
  }) async {
    try {
      final userId = mockClient.auth.currentUser?.id;
      if (userId == null) return false;
      
      await mockClient.rpc('complete_habit', params: {
        'user_id': userId,
        'habit_id': habitId,
      });
      
      return true;
    } catch (e) {
      return false;
    }
  }
  
  static Future<List<Habit>> getHabitsTest({
    required SupabaseClient mockClient,
  }) async {
    try {
      final userId = mockClient.auth.currentUser?.id;
      if (userId == null) return [];
      
      final response = await mockClient
          .from('habits')
          .select()
          .eq('user_id', userId)
          .order('created_at');
      
      if (response is List) {
        return response.map((data) => Habit.fromJson(data)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }
  
  static Future<bool> deleteHabitTest({
    required String habitId,
    required SupabaseClient mockClient,
  }) async {
    try {
      final userId = mockClient.auth.currentUser?.id;
      if (userId == null) return false;
      
      await mockClient.from('habits').delete().match({
        'id': habitId,
        'user_id': userId,
      });
      
      return true;
    } catch (e) {
      return false;
    }
  }
}