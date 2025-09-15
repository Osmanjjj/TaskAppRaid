/// レベルアップシステムの計算ユーティリティ
class LevelCalculator {
  /// レベルに応じた必要経験値を計算
  /// レベルが上がるごとに必要経験値が増加
  static int getRequiredExp(int level) {
    if (level <= 1) return 100;
    
    // 基本値100 + レベル×50の追加経験値が必要
    // Lv.1: 100 EXP
    // Lv.2: 150 EXP
    // Lv.3: 200 EXP
    // Lv.4: 250 EXP
    // Lv.5: 300 EXP
    // Lv.10: 550 EXP
    // Lv.20: 1050 EXP
    // Lv.50: 2550 EXP
    // Lv.100: 5050 EXP
    return 100 + (level - 1) * 50;
  }
  
  /// 累積経験値からレベルを計算
  static int calculateLevel(int totalExp) {
    int level = 1;
    int expNeeded = 0;
    
    while (totalExp >= expNeeded) {
      expNeeded += getRequiredExp(level);
      if (totalExp >= expNeeded) {
        level++;
      } else {
        break;
      }
    }
    
    return level;
  }
  
  /// 現在のレベルでの経験値進捗を計算
  static int getCurrentLevelExp(int totalExp) {
    int level = 1;
    int usedExp = 0;
    
    while (totalExp >= usedExp + getRequiredExp(level)) {
      usedExp += getRequiredExp(level);
      level++;
    }
    
    return totalExp - usedExp;
  }
  
  /// 次のレベルまでに必要な経験値を計算
  static int getExpToNextLevel(int totalExp) {
    int currentLevel = calculateLevel(totalExp);
    int currentLevelExp = getCurrentLevelExp(totalExp);
    int requiredExp = getRequiredExp(currentLevel);
    
    return requiredExp - currentLevelExp;
  }
  
  /// レベルアップ可能かチェック
  static bool canLevelUp(int totalExp) {
    int currentLevel = calculateLevel(totalExp);
    int currentLevelExp = getCurrentLevelExp(totalExp);
    int requiredExp = getRequiredExp(currentLevel);
    
    return currentLevelExp >= requiredExp;
  }
  
  /// レベルまでの累積経験値を計算
  static int getTotalExpForLevel(int targetLevel) {
    if (targetLevel <= 1) return 0;
    
    int totalExp = 0;
    for (int level = 1; level < targetLevel; level++) {
      totalExp += getRequiredExp(level);
    }
    
    return totalExp;
  }
}