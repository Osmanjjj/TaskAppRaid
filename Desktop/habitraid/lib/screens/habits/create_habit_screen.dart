import 'package:flutter/material.dart';
import '../../services/habit_service.dart';

class CreateHabitScreen extends StatefulWidget {
  const CreateHabitScreen({super.key});

  @override
  State<CreateHabitScreen> createState() => _CreateHabitScreenState();
}

class _CreateHabitScreenState extends State<CreateHabitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _habitService = HabitService();

  String _selectedCategory = 'health';
  String _selectedDifficulty = 'normal';
  String _selectedFrequency = 'daily';
  List<int> _selectedWeekdays = [1, 2, 3, 4, 5]; // Mon-Fri default
  TimeOfDay? _reminderTime;
  bool _isLoading = false;

  final Map<String, String> _categoryNames = {
    'health': '健康',
    'fitness': 'フィットネス',
    'learning': '学習',
    'work': '仕事',
    'mindfulness': 'マインドフルネス',
    'other': 'その他',
  };

  final Map<String, IconData> _categoryIcons = {
    'health': Icons.favorite,
    'fitness': Icons.fitness_center,
    'learning': Icons.school,
    'work': Icons.work,
    'mindfulness': Icons.self_improvement,
    'other': Icons.category,
  };

  final Map<String, Color> _difficultyColors = {
    'easy': Colors.green,
    'normal': Colors.blue,
    'hard': Colors.red,
  };

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectReminderTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _reminderTime = picked;
      });
    }
  }

  Future<void> _createHabit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      Map<String, dynamic>? frequencyDetails;
      if (_selectedFrequency == 'weekly') {
        frequencyDetails = {
          'days': _selectedWeekdays,
        };
      }

      String? reminderTimeStr;
      if (_reminderTime != null) {
        reminderTimeStr = '${_reminderTime!.hour.toString().padLeft(2, '0')}:'
            '${_reminderTime!.minute.toString().padLeft(2, '0')}:00';
      }

      await _habitService.createHabit(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        category: _selectedCategory,
        difficulty: _selectedDifficulty,
        frequency: _selectedFrequency,  // 'daily' or 'weekly'
        frequencyDetails: frequencyDetails,  // {'days': [1,2,3,4,5]} for weekly
        reminderTime: reminderTimeStr,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('習慣を作成しました！'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('習慣の作成に失敗しました: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildWeekdaySelector() {
    final weekdays = ['月', '火', '水', '木', '金', '土', '日'];
    return Wrap(
      spacing: 8,
      children: List.generate(7, (index) {
        final dayNumber = index + 1;
        final isSelected = _selectedWeekdays.contains(dayNumber);
        return FilterChip(
          label: Text(weekdays[index]),
          selected: isSelected,
          onSelected: (selected) {
            setState(() {
              if (selected) {
                _selectedWeekdays.add(dayNumber);
              } else {
                _selectedWeekdays.remove(dayNumber);
              }
              _selectedWeekdays.sort();
            });
          },
          selectedColor: Colors.purple.shade100,
          checkmarkColor: Colors.purple,
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('新しい習慣'),
        backgroundColor: Colors.purple.shade700,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.purple.shade50,
              Colors.blue.shade50,
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '習慣の名前',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            hintText: '例: 朝のランニング',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.edit),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return '習慣の名前を入力してください';
                            }
                            if (value.length > 50) {
                              return '50文字以内で入力してください';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Description
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '説明（任意）',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText: '習慣の詳細や目標を入力',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Category
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'カテゴリー',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: _categoryNames.entries.map((entry) {
                            return ChoiceChip(
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _categoryIcons[entry.key],
                                    size: 18,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(entry.value),
                                ],
                              ),
                              selected: _selectedCategory == entry.key,
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() {
                                    _selectedCategory = entry.key;
                                  });
                                }
                              },
                              selectedColor: Colors.purple.shade100,
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Difficulty
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '難易度',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _DifficultyOption(
                                label: '簡単',
                                value: 'easy',
                                color: _difficultyColors['easy']!,
                                points: 8,
                                isSelected: _selectedDifficulty == 'easy',
                                onTap: () {
                                  setState(() {
                                    _selectedDifficulty = 'easy';
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _DifficultyOption(
                                label: '普通',
                                value: 'normal',
                                color: _difficultyColors['normal']!,
                                points: 10,
                                isSelected: _selectedDifficulty == 'normal',
                                onTap: () {
                                  setState(() {
                                    _selectedDifficulty = 'normal';
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _DifficultyOption(
                                label: '困難',
                                value: 'hard',
                                color: _difficultyColors['hard']!,
                                points: 15,
                                isSelected: _selectedDifficulty == 'hard',
                                onTap: () {
                                  setState(() {
                                    _selectedDifficulty = 'hard';
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Frequency
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '頻度',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: RadioListTile<String>(
                                title: const Text('毎日'),
                                value: 'daily',
                                groupValue: _selectedFrequency,
                                onChanged: (value) {
                                  setState(() {
                                    _selectedFrequency = value!;
                                  });
                                },
                              ),
                            ),
                            Expanded(
                              child: RadioListTile<String>(
                                title: const Text('週間'),
                                value: 'weekly',
                                groupValue: _selectedFrequency,
                                onChanged: (value) {
                                  setState(() {
                                    _selectedFrequency = value!;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                        if (_selectedFrequency == 'weekly') ...[
                          const SizedBox(height: 8),
                          const Text(
                            '実施する曜日',
                            style: TextStyle(fontSize: 14),
                          ),
                          const SizedBox(height: 8),
                          _buildWeekdaySelector(),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Reminder
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'リマインダー（任意）',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ListTile(
                          leading: const Icon(Icons.alarm),
                          title: Text(
                            _reminderTime != null
                                ? '${_reminderTime!.hour.toString().padLeft(2, '0')}:'
                                    '${_reminderTime!.minute.toString().padLeft(2, '0')}'
                                : 'リマインダーを設定',
                          ),
                          trailing: _reminderTime != null
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    setState(() {
                                      _reminderTime = null;
                                    });
                                  },
                                )
                              : null,
                          onTap: _selectReminderTime,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Create button
                ElevatedButton(
                  onPressed: _isLoading ? null : _createHabit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text(
                          '習慣を作成',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DifficultyOption extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final int points;
  final bool isSelected;
  final VoidCallback onTap;

  const _DifficultyOption({
    required this.label,
    required this.value,
    required this.color,
    required this.points,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.2) : Colors.white,
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : Colors.grey.shade700,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '+$points BP',
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? color : Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}