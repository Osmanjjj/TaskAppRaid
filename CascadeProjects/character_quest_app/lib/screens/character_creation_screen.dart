import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/character_provider.dart';
import '../providers/auth_provider.dart';
import '../services/character_service.dart';
import '../models/character.dart';

class CharacterCreationScreen extends StatefulWidget {
  const CharacterCreationScreen({super.key});

  @override
  State<CharacterCreationScreen> createState() => _CharacterCreationScreenState();
}

class _CharacterCreationScreenState extends State<CharacterCreationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _characterService = CharacterService();
  bool _isCreating = false;
  String? _selectedAvatar = 'warrior';

  final List<CharacterOption> _characterOptions = [
    CharacterOption(
      id: 'warrior',
      name: '戦士',
      description: 'バランスの取れた近接戦闘のエキスパート',
      icon: Icons.shield,
      color: Colors.red,
      stats: {'hp': 120, 'atk': 25, 'def': 30, 'speed': 20},
    ),
    CharacterOption(
      id: 'mage',
      name: '魔法使い',
      description: '強力な魔法を操る知識の探求者',
      icon: Icons.auto_fix_high,
      color: Colors.purple,
      stats: {'hp': 80, 'atk': 35, 'def': 15, 'speed': 25},
    ),
    CharacterOption(
      id: 'rogue',
      name: '盗賊',
      description: '素早い動きと高い回避力を持つ影の住人',
      icon: Icons.visibility_off,
      color: Colors.grey,
      stats: {'hp': 90, 'atk': 30, 'def': 20, 'speed': 40},
    ),
    CharacterOption(
      id: 'healer',
      name: '聖職者',
      description: '仲間を癒し、サポートする守護者',
      icon: Icons.favorite,
      color: Colors.green,
      stats: {'hp': 100, 'atk': 20, 'def': 25, 'speed': 30},
    ),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createCharacter() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isCreating = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final characterProvider = Provider.of<CharacterProvider>(context, listen: false);
      
      if (authProvider.user == null) {
        throw Exception('ユーザーが認証されていません');
      }

      final selectedOption = _characterOptions.firstWhere((o) => o.id == _selectedAvatar);
      
      print('Creating character: name=${_nameController.text.trim()}, class=${selectedOption.name}, userId=${authProvider.user!.id}');
      
      // Create character with selected class
      final newCharacter = await _characterService.createCharacter(
        userId: authProvider.user!.id,
        name: _nameController.text.trim(),
        characterClass: selectedOption.name,
      );

      print('Character creation result: ${newCharacter != null ? 'Success - id=${newCharacter.id}' : 'Failed'}');

      if (newCharacter != null) {
        // Reload character data
        print('Reloading character data...');
        await characterProvider.loadCharacter(authProvider.user!.id);
        print('Character reload complete');
        
        if (!mounted) return;
        
        // Show success animation
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selectedOption.icon,
                    size: 80,
                    color: selectedOption.color,
                  ).animate()
                    .scale(duration: 600.ms, curve: Curves.elasticOut)
                    .then()
                    .shimmer(duration: 1000.ms),
                  const SizedBox(height: 24),
                  Text(
                    'キャラクター作成完了！',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_nameController.text}の冒険が始まります',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pushReplacementNamed('/');
                    },
                    child: const Text('冒険を始める'),
                  ),
                ],
              ),
            ).animate()
              .fadeIn(duration: 300.ms)
              .scale(begin: const Offset(0.8, 0.8)),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('キャラクター作成に失敗しました: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).primaryColor.withOpacity(0.1),
              Theme.of(context).primaryColor.withOpacity(0.05),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'キャラクター作成',
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ).animate()
                      .fadeIn(duration: 600.ms)
                      .slideY(begin: -0.2, end: 0),
                    const SizedBox(height: 8),
                    Text(
                      'あなたの分身となるキャラクターを作成しましょう',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ).animate()
                      .fadeIn(delay: 200.ms, duration: 600.ms),
                    const SizedBox(height: 40),
                    
                    // Character name input
                    Container(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: 'キャラクター名',
                          hintText: '冒険者の名前を入力',
                          prefixIcon: const Icon(Icons.person),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Theme.of(context).cardColor,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'キャラクター名を入力してください';
                          }
                          if (value.trim().length < 2) {
                            return 'キャラクター名は2文字以上で入力してください';
                          }
                          if (value.trim().length > 20) {
                            return 'キャラクター名は20文字以内で入力してください';
                          }
                          return null;
                        },
                      ),
                    ).animate()
                      .fadeIn(delay: 400.ms, duration: 600.ms)
                      .slideX(begin: -0.2, end: 0),
                    const SizedBox(height: 32),
                    
                    // Character class selection
                    Text(
                      'クラスを選択',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ).animate()
                      .fadeIn(delay: 600.ms, duration: 600.ms),
                    const SizedBox(height: 16),
                    
                    // Character options grid
                    Container(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 1.2,
                        ),
                        itemCount: _characterOptions.length,
                        itemBuilder: (context, index) {
                          final option = _characterOptions[index];
                          final isSelected = _selectedAvatar == option.id;
                          
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedAvatar = option.id;
                              });
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected 
                                    ? option.color 
                                    : Colors.transparent,
                                  width: 3,
                                ),
                                boxShadow: isSelected ? [
                                  BoxShadow(
                                    color: option.color.withOpacity(0.3),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ] : null,
                              ),
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    option.icon,
                                    size: 48,
                                    color: option.color,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    option.name,
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    option.description,
                                    style: Theme.of(context).textTheme.bodySmall,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ).animate()
                              .fadeIn(
                                delay: (800 + index * 100).ms,
                                duration: 600.ms,
                              )
                              .scale(
                                begin: const Offset(0.8, 0.8),
                                delay: (800 + index * 100).ms,
                              ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 40),
                    
                    // Create button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isCreating ? null : _createCharacter,
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          backgroundColor: Theme.of(context).primaryColor,
                          foregroundColor: Colors.white,
                        ),
                        child: _isCreating
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : const Text(
                                'キャラクターを作成',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ).animate()
                      .fadeIn(delay: 1200.ms, duration: 600.ms)
                      .slideY(begin: 0.2, end: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CharacterOption {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final Map<String, int> stats;

  CharacterOption({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.stats,
  });
}