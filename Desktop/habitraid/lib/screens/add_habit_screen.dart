import 'package:flutter/material.dart';
import '../main.dart';
import '../models/habit.dart';

class AddHabitScreen extends StatefulWidget {
  const AddHabitScreen({super.key});

  @override
  State<AddHabitScreen> createState() => _AddHabitScreenState();
}

class _AddHabitScreenState extends State<AddHabitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  
  String _selectedDifficulty = 'normal';
  String _selectedFrequency = 'daily';
  String? _selectedCategoryId;
  String _selectedIcon = '📝';
  String _selectedColor = '#4ECDC4';
  TimeOfDay? _reminderTime;
  List<int> _selectedDays = [1, 2, 3, 4, 5]; // 平日デフォルト
  List<HabitCategory> _categories = [];
  bool _isLoading = false;

  final List<String> _icons = [
    '📝', '💪', '🏃', '📚', '🎯', '💻', '🎨', '🎵',
    '🧘', '💊', '💰', '🌱', '📱', '🏋️', '🚴', '🏊',
    '⚽', '🏀', '🎾', '🥊', '🎮', '📖', '✍️', '🗣️',
    '🧠', '💡', '🔬', '🎭', '🎪', '🎬', '📷', '🎸'
  ];

  final List<String> _colors = [
    '#FF6B6B', '#4ECDC4', '#45B7D1', '#96CEB4', '#FFEAA7',
    '#DDA0DD', '#98D8C8', '#F7DC6F', '#F8B739', '#52B3D0',
    '#C8E6C9', '#FFCDD2', '#E1BEE7', '#C5CAE9', '#B3E5FC'
  ];

  final Map<String, String> _difficultyLabels = {
    'easy': 'かんたん',
    'normal': 'ふつう',
    'hard': 'むずかしい',
  };

  final Map<String, String> _frequencyLabels = {
    'daily': '毎日',
    'weekly': '週X回',
    'custom': 'カスタム',
  };

  final List<String> _weekDays = ['月', '火', '水', '木', '金', '土', '日'];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final response = await supabase
          .from('habit_categories')
          .select()
          .order('sort_order');
      
      if (response != null && response is List && response.isNotEmpty) {
        setState(() {
          _categories = response
              .map((e) => HabitCategory.fromJson(e))
              .toList();
          if (_categories.isNotEmpty) {
            _selectedCategoryId = _categories.first.id;
          }
        });
      } else {
        // カテゴリがない場合はデフォルトカテゴリを作成
        print('No categories found, creating defaults...');
        await _createDefaultCategories();
      }
    } catch (e) {
      print('Error loading categories: $e');
      // エラーが発生した場合もデフォルトカテゴリの作成を試みる
      await _createDefaultCategories();
    }
  }

  Future<void> _createDefaultCategories() async {
    try {
      final defaultCategories = [
        {'name': '運動', 'icon': '🏃', 'color': '#FF6B6B', 'sort_order': 1},
        {'name': '学習', 'icon': '📚', 'color': '#4ECDC4', 'sort_order': 2},
        {'name': '健康', 'icon': '💪', 'color': '#45B7D1', 'sort_order': 3},
        {'name': '仕事', 'icon': '💼', 'color': '#96CEB4', 'sort_order': 4},
        {'name': '趣味', 'icon': '🎨', 'color': '#FFEAA7', 'sort_order': 5},
      ];

      for (final category in defaultCategories) {
        await supabase.from('habit_categories').insert(category).select();
      }

      // 再度カテゴリを読み込む
      await _loadCategories();
    } catch (e) {
      print('Error creating default categories: $e');
    }
  }

  Future<void> _saveHabit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');

      // 頻度設定（データベースの制約に合わせて'daily'または'weekly'のみ）
      String dbFrequency = _selectedFrequency;
      if (_selectedFrequency == 'custom') {
        // カスタムの場合はweeklyとして扱う
        dbFrequency = 'weekly';
      }
      
      // 選択された曜日（週間の場合）
      List<int> targetDays = [1, 2, 3, 4, 5, 6, 0]; // デフォルトは全曜日
      if (_selectedFrequency == 'weekly' || _selectedFrequency == 'custom') {
        targetDays = _selectedDays.isNotEmpty ? _selectedDays : [1, 2, 3, 4, 5, 6, 0];
      }

      // 習慣を保存
      final habitData = {
        'user_id': userId,
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
        'difficulty': _selectedDifficulty,
        'frequency': dbFrequency,  // 'daily' or 'weekly' only
        'target_days': targetDays,
        'icon': _selectedIcon,
        'color': _selectedColor,
        'reminder_time': _reminderTime != null
            ? '${_reminderTime!.hour.toString().padLeft(2, '0')}:${_reminderTime!.minute.toString().padLeft(2, '0')}:00'
            : null,
        'is_active': true,
      };
      
      // カテゴリを追加（カテゴリ名として保存）
      if (_selectedCategory != null) {
        habitData['category'] = _selectedCategory;
      }
      
      await supabase.from('habits').insert(habitData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('習慣を追加しました！'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      print('Error saving habit: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('エラー: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('習慣を追加'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // タイトル
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'タイトル *',
                        hintText: '例: 朝のランニング',
                        border: OutlineInputBorder(),
                      ),
                      maxLength: 30,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'タイトルを入力してください';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // 説明
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: '説明',
                        hintText: '習慣の詳細を入力',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),

                    // カテゴリ
                    const Text('カテゴリ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedCategoryId,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      items: _categories.map((category) {
                        return DropdownMenuItem(
                          value: category.id,
                          child: Row(
                            children: [
                              Text(category.icon ?? '📁'),
                              const SizedBox(width: 8),
                              Text(category.name),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _selectedCategoryId = value);
                      },
                    ),
                    const SizedBox(height: 16),

                    // 難易度
                    const Text('難易度', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Row(
                      children: _difficultyLabels.entries.map((entry) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ChoiceChip(
                              label: Text(entry.value),
                              selected: _selectedDifficulty == entry.key,
                              selectedColor: _getDifficultyColor(entry.key),
                              onSelected: (selected) {
                                setState(() => _selectedDifficulty = entry.key);
                              },
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // 頻度
                    const Text('頻度', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Row(
                      children: _frequencyLabels.entries.map((entry) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ChoiceChip(
                              label: Text(entry.value),
                              selected: _selectedFrequency == entry.key,
                              onSelected: (selected) {
                                setState(() => _selectedFrequency = entry.key);
                              },
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    
                    // 曜日選択（週X回またはカスタムの場合）
                    if (_selectedFrequency != 'daily') ...[
                      const SizedBox(height: 16),
                      const Text('実施する曜日', style: TextStyle(fontSize: 14)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: List.generate(7, (index) {
                          return FilterChip(
                            label: Text(_weekDays[index]),
                            selected: _selectedDays.contains(index + 1),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedDays.add(index + 1);
                                } else {
                                  _selectedDays.remove(index + 1);
                                }
                                _selectedDays.sort();
                              });
                            },
                          );
                        }),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // アイコン選択
                    const Text('アイコン', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 200,
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 8,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemCount: _icons.length,
                        itemBuilder: (context, index) {
                          final icon = _icons[index];
                          return InkWell(
                            onTap: () {
                              setState(() => _selectedIcon = icon);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: _selectedIcon == icon
                                    ? Colors.blue.withOpacity(0.3)
                                    : Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _selectedIcon == icon
                                      ? Colors.blue
                                      : Colors.grey.withOpacity(0.3),
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: Text(icon, style: const TextStyle(fontSize: 24)),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // カラー選択
                    const Text('カラー', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 50,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _colors.length,
                        itemBuilder: (context, index) {
                          final color = _colors[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: InkWell(
                              onTap: () {
                                setState(() => _selectedColor = color);
                              },
                              child: Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: Color(int.parse(color.substring(1), radix: 16) + 0xFF000000),
                                  borderRadius: BorderRadius.circular(25),
                                  border: Border.all(
                                    color: _selectedColor == color
                                        ? Colors.black
                                        : Colors.grey.withOpacity(0.3),
                                    width: _selectedColor == color ? 3 : 1,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // リマインダー
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('リマインダー'),
                      subtitle: Text(
                        _reminderTime != null
                            ? '${_reminderTime!.hour.toString().padLeft(2, '0')}:${_reminderTime!.minute.toString().padLeft(2, '0')}'
                            : '設定なし',
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: _reminderTime ?? TimeOfDay.now(),
                          );
                          if (time != null) {
                            setState(() => _reminderTime = time);
                          }
                        },
                        child: Text(_reminderTime != null ? '変更' : '設定'),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // 保存ボタン
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _saveHabit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          '習慣を追加',
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return Colors.green;
      case 'normal':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}