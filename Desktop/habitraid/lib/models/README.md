# HabitRaid Models

This directory contains all the data models for the HabitRaid app, based on the database schema. Each model includes proper JSON serialization/deserialization, factory constructors, and helper methods.

## Model Files

### 1. `habit.dart`
- **HabitCategory**: Categories for organizing habits
- **HabitFrequency**: Frequency configuration for habits (daily, weekly, custom)
- **Habit**: Main habit model with all habit properties
- **HabitLog**: Records of completed habits with points and streaks

### 2. `character.dart`
- **CharacterSkill**: Individual character skills with damage multipliers
- **Character**: Base character data with stats and skills
- **SkillLevels**: User's skill upgrade levels
- **UserCharacter**: User-owned characters with levels and experience

### 3. `crystal.dart`
- **Crystal**: User's crystal balance (blue, green, gold, rainbow)
- **CrystalLog**: History of crystal transactions

### 4. `raid.dart`
- **AttackPattern**: Boss attack patterns and abilities
- **RaidReward**: Reward configuration for raids
- **RaidBoss**: Boss data with HP, element, and rewards
- **RaidBattle**: Active raid battles with participants
- **BattleParticipant**: Individual user participation in raids

### 5. `guild.dart`
- **GuildQuestReward**: Rewards for guild quests
- **Guild**: Guild data with members and level
- **GuildMember**: Individual guild membership records
- **GuildQuest**: Guild-wide objectives and progress

### 6. `user.dart`
- **User**: Core user data with level and experience
- **Friendship**: Friend relationships between users
- **Support**: Support messages between friends
- **RankingEntry**: Individual ranking positions
- **Ranking**: Leaderboard data for different categories

### 7. `gacha.dart`
- **GachaPoolItem**: Individual items in gacha pools
- **GachaPool**: Gacha banners with costs and availability
- **GachaHistory**: Record of user's gacha pulls
- **GachaResult**: Results from performing gacha pulls

### 8. `subscription.dart`
- **SubscriptionFeatures**: Feature flags for subscription plans
- **SubscriptionPlan**: Available subscription plans
- **UserSubscription**: User's active subscriptions

## Usage

Import all models:
```dart
import 'package:habitraid/models/models.dart';
```

Or import specific models:
```dart
import 'package:habitraid/models/habit.dart';
import 'package:habitraid/models/character.dart';
```

## JSON Serialization

All models support JSON serialization using the `json_annotation` package. To generate the `.g.dart` files, run:

```bash
flutter packages pub run build_runner build
```

## Key Features

### 1. Type Safety
- All models use proper Dart types
- DateTime objects for timestamps
- Enums for status fields where appropriate
- Nullable fields marked correctly

### 2. JSONB Support
- Complex fields like skills, rewards, and frequency are properly handled
- Automatic conversion between JSON and Dart objects

### 3. Helper Methods
- Calculated properties (e.g., `levelProgress`, `remainingTime`)
- Status checkers (e.g., `isActive`, `hasExpired`)
- Display formatters (e.g., `formattedPrice`, `displayName`)

### 4. Relationships
- Models can include related objects for eager loading
- Foreign key relationships are maintained

### 5. Immutability
- All models are immutable with `copyWith` methods
- State changes create new instances

## Database Schema Alignment

These models are designed to match the database schema in `/supabase/migrations/10_habitraid_complete_schema.sql`. Key mappings:

- Snake case database fields → camelCase Dart properties
- JSONB fields → Complex Dart objects
- Foreign keys → String IDs with optional related objects
- Timestamps → DateTime objects

## Best Practices

1. **Always use factory constructors for JSON parsing**
   ```dart
   final habit = Habit.fromJson(json);
   ```

2. **Use copyWith for updates**
   ```dart
   final updatedHabit = habit.copyWith(isActive: false);
   ```

3. **Check status with helper methods**
   ```dart
   if (subscription.isActive) {
     // Handle active subscription
   }
   ```

4. **Use calculated properties for derived data**
   ```dart
   final progress = user.levelProgress; // 0.0 to 1.0
   ```

## Error Handling

Models include robust error handling for:
- Missing JSON fields (with defaults)
- Invalid data types
- Null values in required fields
- JSONB parsing errors

## Testing

Each model can be easily tested with JSON fixtures:
```dart
final json = {'id': '123', 'name': 'Test Habit', ...};
final habit = Habit.fromJson(json);
expect(habit.name, equals('Test Habit'));
```