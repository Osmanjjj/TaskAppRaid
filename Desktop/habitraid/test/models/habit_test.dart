import 'package:flutter_test/flutter_test.dart';
import 'package:habitraid/models/habit.dart';

void main() {
  group('Habit Model Tests', () {
    test('Habit.fromJson creates correct Habit object', () {
      // Arrange
      final json = {
        'id': '123',
        'title': 'テスト習慣',
        'description': 'テスト説明',
        'user_id': 'user123',
        'is_active': true,
        'frequency': {'type': 'daily'},
        'difficulty': 'normal',
        'created_at': '2024-01-01T00:00:00Z',
        'updated_at': '2024-01-01T00:00:00Z',
      };
      
      // Act
      final habit = Habit.fromJson(json);
      
      // Assert
      expect(habit.id, '123');
      expect(habit.title, 'テスト習慣');
      expect(habit.description, 'テスト説明');
      expect(habit.userId, 'user123');
      expect(habit.isActive, true);
      expect(habit.frequency.type, 'daily');
      expect(habit.difficulty, 'normal');
    });
    
    test('Habit.toJson returns correct JSON', () {
      // Arrange
      final habit = Habit(
        id: '123',
        title: 'テスト習慣',
        description: 'テスト説明',
        userId: 'user123',
        isActive: true,
        frequency: HabitFrequency(type: 'daily'),
        createdAt: DateTime.parse('2024-01-01T00:00:00Z'),
        updatedAt: DateTime.parse('2024-01-01T00:00:00Z'),
      );
      
      // Act
      final json = habit.toJson();
      
      // Assert
      expect(json['id'], '123');
      expect(json['title'], 'テスト習慣');
      expect(json['description'], 'テスト説明');
      expect(json['user_id'], 'user123');
      expect(json['is_active'], true);
      expect(json['frequency']['type'], 'daily');
    });
    
    test('Habit validates required fields', () {
      // Arrange
      final validHabit = Habit(
        id: '123',
        title: 'Valid Title',
        description: 'Valid Description',
        userId: 'user123',
        isActive: true,
        frequency: HabitFrequency(type: 'daily'),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      
      // Assert
      expect(validHabit.title.isNotEmpty, true);
      expect(validHabit.userId.isNotEmpty, true);
    });
    
    test('HabitFrequency handles different types', () {
      // Daily frequency
      final daily = HabitFrequency(type: 'daily');
      expect(daily.type, 'daily');
      
      // Weekly frequency with specific days
      final weekly = HabitFrequency(
        type: 'weekly',
        days: [1, 3, 5], // Monday, Wednesday, Friday
      );
      expect(weekly.type, 'weekly');
      expect(weekly.days, [1, 3, 5]);
      
      // Custom frequency with target
      final custom = HabitFrequency(
        type: 'custom',
        target: 3,
      );
      expect(custom.type, 'custom');
      expect(custom.target, 3);
    });
  });
}