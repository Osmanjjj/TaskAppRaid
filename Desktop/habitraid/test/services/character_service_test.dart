import 'package:flutter_test/flutter_test.dart';
import 'package:habitraid/services/character_service.dart';

void main() {
  group('CharacterService Tests', () {
    test('calculateExpRequired returns correct experience for level', () {
      // Test level 1
      expect(CharacterService.calculateExpRequired(1), 100);
      
      // Test level 5
      expect(CharacterService.calculateExpRequired(5), 500);
      
      // Test level 10
      expect(CharacterService.calculateExpRequired(10), 1000);
      
      // Test level 20
      expect(CharacterService.calculateExpRequired(20), 2000);
    });
    
    test('calculateDamage returns appropriate damage value', () {
      // Test damage calculation with different parameters
      final damage1 = CharacterService.calculateDamage(
        characterLevel: 10,
        attackPower: 50,
        weaponBonus: 10,
      );
      expect(damage1, greaterThan(0));
      expect(damage1, lessThanOrEqualTo(70)); // 50 + 10 + random(10)
      
      final damage2 = CharacterService.calculateDamage(
        characterLevel: 20,
        attackPower: 100,
        weaponBonus: 25,
      );
      expect(damage2, greaterThan(0));
      expect(damage2, lessThanOrEqualTo(145)); // 100 + 25 + random(20)
    });
    
    test('getLevelFromExp returns correct level', () {
      // Test experience to level conversion
      expect(CharacterService.getLevelFromExp(0), 1);
      expect(CharacterService.getLevelFromExp(50), 1);
      expect(CharacterService.getLevelFromExp(100), 2);
      expect(CharacterService.getLevelFromExp(250), 3);
      expect(CharacterService.getLevelFromExp(500), 5);
      expect(CharacterService.getLevelFromExp(1000), 10);
    });
    
    test('getExpProgressPercentage returns correct percentage', () {
      // Test progress calculation
      final progress1 = CharacterService.getExpProgressPercentage(50, 1);
      expect(progress1, 0.5); // 50/100
      
      final progress2 = CharacterService.getExpProgressPercentage(150, 2);
      expect(progress2, 0.25); // 50/200 (150-100 current, 300-100 required)
      
      final progress3 = CharacterService.getExpProgressPercentage(0, 1);
      expect(progress3, 0.0);
    });
  });
}