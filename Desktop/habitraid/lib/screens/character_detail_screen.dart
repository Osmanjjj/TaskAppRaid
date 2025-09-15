import 'package:flutter/material.dart';
import '../main.dart';
import '../models/character.dart';

class CharacterDetailScreen extends StatefulWidget {
  const CharacterDetailScreen({super.key});

  @override
  State<CharacterDetailScreen> createState() => _CharacterDetailScreenState();
}

class _CharacterDetailScreenState extends State<CharacterDetailScreen> {
  List<UserCharacter> _characters = [];
  bool _isLoading = true;
  UserCharacter? _selectedCharacter;

  @override
  void initState() {
    super.initState();
    _loadCharacters();
  }

  Future<void> _loadCharacters() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      final response = await supabase
          .rpc('get_user_characters', params: {'p_user_id': userId});

      setState(() {
        _characters = (response as List)
            .map((json) => UserCharacter.fromJson(json))
            .toList();
        if (_characters.isNotEmpty) {
          _selectedCharacter = _characters.firstWhere(
            (c) => c.isMain,
            orElse: () => _characters.first,
          );
        }
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading characters: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _setMainCharacter(UserCharacter character) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      // まず全てのキャラクターのis_mainをfalseに
      await supabase
          .from('user_characters')
          .update({'is_main': false})
          .eq('user_id', userId);

      // 選択したキャラクターをメインに
      await supabase
          .from('user_characters')
          .update({'is_main': true})
          .eq('id', character.id);

      await _loadCharacters();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${character.name}をメインキャラクターに設定しました'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('エラー: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color _getRarityColor(int rarity) {
    switch (rarity) {
      case 1:
        return Colors.grey;
      case 2:
        return Colors.green;
      case 3:
        return Colors.blue;
      case 4:
        return Colors.purple;
      case 5:
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _getRarityText(int rarity) {
    switch (rarity) {
      case 1:
        return 'コモン';
      case 2:
        return 'レア';
      case 3:
        return 'スーパーレア';
      case 4:
        return 'ウルトラレア';
      case 5:
        return 'レジェンド';
      default:
        return '不明';
    }
  }

  IconData _getElementIcon(String? element) {
    switch (element) {
      case 'fire':
        return Icons.local_fire_department;
      case 'water':
        return Icons.water_drop;
      case 'earth':
        return Icons.terrain;
      case 'wind':
        return Icons.air;
      case 'light':
        return Icons.light_mode;
      case 'dark':
        return Icons.dark_mode;
      default:
        return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.grey[900],
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_characters.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.grey[900],
        appBar: AppBar(
          title: const Text('キャラクター'),
          backgroundColor: Colors.purple,
        ),
        body: const Center(
          child: Text(
            'キャラクターがいません',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[900],
      appBar: AppBar(
        title: const Text('キャラクター'),
        backgroundColor: Colors.purple,
      ),
      body: Row(
        children: [
          // キャラクターリスト
          Container(
            width: 120,
            color: Colors.grey[850],
            child: ListView.builder(
              itemCount: _characters.length,
              itemBuilder: (context, index) {
                final character = _characters[index];
                final isSelected = character.id == _selectedCharacter?.id;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedCharacter = character;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.all(4),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.purple.withOpacity(0.3)
                          : Colors.grey[800],
                      border: Border.all(
                        color: isSelected
                            ? Colors.purple
                            : _getRarityColor(character.rarity),
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        // キャラクターアイコン
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: _getRarityColor(character.rarity)
                                .withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              character.name.substring(0, 1),
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: _getRarityColor(character.rarity),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Lv.${character.level}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                        if (character.isMain)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'MAIN',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // キャラクター詳細
          Expanded(
            child: _selectedCharacter != null
                ? SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // キャラクター情報カード
                        Card(
                          color: Colors.grey[800],
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    // キャラクターイメージ
                                    Container(
                                      width: 100,
                                      height: 100,
                                      decoration: BoxDecoration(
                                        color: _getRarityColor(
                                                _selectedCharacter!.rarity)
                                            .withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: _getRarityColor(
                                              _selectedCharacter!.rarity),
                                          width: 2,
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          _selectedCharacter!.name
                                              .substring(0, 1),
                                          style: TextStyle(
                                            fontSize: 48,
                                            fontWeight: FontWeight.bold,
                                            color: _getRarityColor(
                                                _selectedCharacter!.rarity),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    // 基本情報
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _selectedCharacter!.name,
                                            style: const TextStyle(
                                              fontSize: 24,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _getRarityColor(
                                                      _selectedCharacter!
                                                          .rarity),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  _getRarityText(
                                                      _selectedCharacter!
                                                          .rarity),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Icon(
                                                _getElementIcon(
                                                    _selectedCharacter!
                                                        .element),
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                _selectedCharacter!.element ??
                                                    '無属性',
                                                style: const TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            _selectedCharacter!.description ??
                                                '',
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                // レベルと経験値
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'レベル ${_selectedCharacter!.level}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          'EXP: ${_selectedCharacter!.experience}/${_selectedCharacter!.level * 100}',
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    LinearProgressIndicator(
                                      value: _selectedCharacter!.experience /
                                          (_selectedCharacter!.level * 100),
                                      backgroundColor: Colors.grey[700],
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        _getRarityColor(
                                            _selectedCharacter!.rarity),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // ステータスカード
                        Card(
                          color: Colors.grey[800],
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'ステータス',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _buildStatRow(
                                  '攻撃力',
                                  _selectedCharacter!.attack,
                                  Icons.local_fire_department,
                                  Colors.red,
                                ),
                                _buildStatRow(
                                  '防御力',
                                  _selectedCharacter!.defense,
                                  Icons.security,
                                  Colors.blue,
                                ),
                                _buildStatRow(
                                  'HP',
                                  _selectedCharacter!.hp,
                                  Icons.favorite,
                                  Colors.green,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // アクションボタン
                        if (!_selectedCharacter!.isMain)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () =>
                                  _setMainCharacter(_selectedCharacter!),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.amber,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: const Text(
                                'メインキャラクターに設定',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : const Center(
                    child: Text(
                      'キャラクターを選択してください',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, int value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            value.toString(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}