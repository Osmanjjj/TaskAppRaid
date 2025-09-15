import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/inventory_service.dart';
import '../theme/app_theme.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<InventoryItem> _inventory = [];
  Map<String, InventoryItem?> _equippedItems = {};
  bool _isLoading = true;
  String _selectedFilter = 'all';
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadInventory();
  }
  
  Future<void> _loadInventory() async {
    setState(() => _isLoading = true);
    
    try {
      final inventory = await InventoryService.getInventory();
      final equipped = await InventoryService.getEquippedItems();
      
      setState(() {
        _inventory = inventory;
        _equippedItems = equipped;
        _isLoading = false;
      });
    } catch (e) {
      print('インベントリ読み込みエラー: $e');
      setState(() => _isLoading = false);
    }
  }
  
  List<InventoryItem> get _filteredInventory {
    if (_selectedFilter == 'all') {
      return _inventory;
    }
    return _inventory.where((item) => item.item.itemType == _selectedFilter).toList();
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.gameBackground,
      appBar: AppBar(
        title: const Text('インベントリ'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.accentColor,
          tabs: const [
            Tab(icon: Icon(Icons.backpack), text: 'アイテム'),
            Tab(icon: Icon(Icons.shield), text: '装備'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildInventoryTab(),
                _buildEquipmentTab(),
              ],
            ),
    );
  }
  
  Widget _buildInventoryTab() {
    return Column(
      children: [
        _buildFilterChips(),
        Expanded(
          child: _filteredInventory.isEmpty
              ? _buildEmptyState()
              : _buildInventoryGrid(),
        ),
      ],
    );
  }
  
  Widget _buildFilterChips() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildFilterChip('all', '全て', Icons.all_inclusive),
          _buildFilterChip('weapon', '武器', Icons.sports_kabaddi),
          _buildFilterChip('armor', '防具', Icons.shield),
          _buildFilterChip('accessory', 'アクセ', Icons.diamond),
          _buildFilterChip('consumable', '消耗品', Icons.local_drink),
          _buildFilterChip('material', '素材', Icons.category),
        ],
      ),
    );
  }
  
  Widget _buildFilterChip(String value, String label, IconData icon) {
    final isSelected = _selectedFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        avatar: Icon(icon, size: 18),
        label: Text(label),
        selected: isSelected,
        selectedColor: AppTheme.accentColor.withOpacity(0.3),
        onSelected: (selected) {
          setState(() {
            _selectedFilter = value;
          });
        },
      ),
    );
  }
  
  Widget _buildInventoryGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.8,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: _filteredInventory.length,
      itemBuilder: (context, index) {
        final item = _filteredInventory[index];
        return _buildInventoryItem(item);
      },
    );
  }
  
  Widget _buildInventoryItem(InventoryItem inventoryItem) {
    final item = inventoryItem.item;
    final isEquipped = inventoryItem.isEquipped;
    
    return GestureDetector(
      onTap: () => _showItemDetails(inventoryItem),
      onLongPress: () => _showItemActions(inventoryItem),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(item.rarityColor).withOpacity(0.3),
              Color(item.rarityColor).withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Color(item.rarityColor),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Color(item.rarityColor).withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            // アイテムコンテンツ
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // アイコン
                Text(
                  item.iconEmoji,
                  style: const TextStyle(fontSize: 32),
                ),
                const SizedBox(height: 4),
                // 名前
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                // 数量（スタック可能な場合）
                if (inventoryItem.quantity > 1)
                  Text(
                    'x${inventoryItem.quantity}',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey[600],
                    ),
                  ),
              ],
            ),
            
            // 装備中マーク
            if (isEquipped)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
            
            // ロックマーク
            if (inventoryItem.locked)
              Positioned(
                top: 4,
                left: 4,
                child: Icon(
                  Icons.lock,
                  size: 16,
                  color: Colors.yellow[700],
                ),
              ),
            
            // 強化レベル
            if (inventoryItem.enhancementLevel > 0)
              Positioned(
                bottom: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '+${inventoryItem.enhancementLevel}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildEquipmentTab() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // キャラクターと装備スロット
          Expanded(
            child: Row(
              children: [
                // 左側: 装備スロット
                Expanded(
                  flex: 2,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildEquipmentSlot('main_weapon', '主武器', Icons.sports_kabaddi),
                      _buildEquipmentSlot('sub_weapon', '副武器', Icons.shield_moon),
                      _buildEquipmentSlot('armor', '防具', Icons.shield),
                      _buildEquipmentSlot('accessory1', 'アクセ1', Icons.diamond),
                      _buildEquipmentSlot('accessory2', 'アクセ2', Icons.diamond),
                    ],
                  ),
                ),
                // 右側: キャラクター表示
                Expanded(
                  child: _buildCharacterDisplay(),
                ),
              ],
            ),
          ),
          // ステータス表示
          _buildStatsDisplay(),
        ],
      ),
    );
  }
  
  Widget _buildEquipmentSlot(String slot, String label, IconData icon) {
    final equippedItem = _equippedItems[slot];
    
    return GestureDetector(
      onTap: () => _showEquipmentSelector(slot),
      child: Container(
        height: 70,
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: equippedItem != null 
              ? Color(equippedItem.item.rarityColor).withOpacity(0.2)
              : Colors.grey[800],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: equippedItem != null
                ? Color(equippedItem.item.rarityColor)
                : Colors.grey[600]!,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 24, color: Colors.grey[400]),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey[500],
                    ),
                  ),
                  Text(
                    equippedItem?.item.name ?? '未装備',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (equippedItem != null)
              Text(
                equippedItem.item.iconEmoji,
                style: const TextStyle(fontSize: 20),
              ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildCharacterDisplay() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '🗡️',
              style: TextStyle(fontSize: 64),
            ),
            SizedBox(height: 8),
            Text(
              'キャラクター',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildStatsDisplay() {
    // 装備からステータスを計算
    int totalAttack = 0;
    int totalDefense = 0;
    int totalHp = 0;
    
    for (var item in _equippedItems.values) {
      if (item != null) {
        totalAttack += (item.item.baseStats['attack'] ?? 0) as int;
        totalDefense += (item.item.baseStats['defense'] ?? 0) as int;
        totalHp += (item.item.baseStats['hp'] ?? 0) as int;
      }
    }
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[850],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatItem('攻撃力', totalAttack, Icons.local_fire_department, Colors.red),
          _buildStatItem('防御力', totalDefense, Icons.shield, Colors.blue),
          _buildStatItem('HP', totalHp, Icons.favorite, Colors.green),
        ],
      ),
    );
  }
  
  Widget _buildStatItem(String label, int value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          '$value',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[500],
          ),
        ),
      ],
    );
  }
  
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 64,
            color: Colors.grey[600],
          ),
          const SizedBox(height: 16),
          Text(
            'アイテムがありません',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'ガチャやクエストでアイテムを獲得しましょう！',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }
  
  void _showItemDetails(InventoryItem inventoryItem) {
    final item = inventoryItem.item;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        title: Row(
          children: [
            Text(item.iconEmoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                item.name,
                style: TextStyle(
                  color: Color(item.rarityColor),
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // レアリティとタイプ
              Row(
                children: [
                  Chip(
                    label: Text(item.rarity),
                    backgroundColor: Color(item.rarityColor).withOpacity(0.3),
                  ),
                  const SizedBox(width: 8),
                  Chip(
                    label: Text(item.typeLabel),
                    backgroundColor: Colors.grey[700],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // 説明
              if (item.description != null) ...[
                Text(
                  item.description!,
                  style: TextStyle(color: Colors.grey[400]),
                ),
                const SizedBox(height: 12),
              ],
              
              // ステータス
              if (item.baseStats.isNotEmpty) ...[
                const Text(
                  'ステータス',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...item.baseStats.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_getStatLabel(entry.key)),
                        Text(
                          '+${entry.value}',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 12),
              ],
              
              // 所持数と売却価格
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('所持数: ${inventoryItem.quantity}'),
                  if (item.sellable)
                    Text('売却価格: ${item.sellPrice}G'),
                ],
              ),
              
              // 強化レベル
              if (inventoryItem.enhancementLevel > 0)
                Text(
                  '強化レベル: +${inventoryItem.enhancementLevel}',
                  style: const TextStyle(color: Colors.blue),
                ),
            ],
          ),
        ),
        actions: [
          if (!inventoryItem.isEquipped && _canEquip(item.itemType))
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _equipItem(inventoryItem);
              },
              child: const Text('装備する'),
            ),
          if (inventoryItem.isEquipped)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _unequipItem(inventoryItem);
              },
              child: const Text('外す'),
            ),
          if (item.sellable && !inventoryItem.isEquipped && !inventoryItem.locked)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _sellItem(inventoryItem);
              },
              child: const Text('売却', style: TextStyle(color: Colors.orange)),
            ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _toggleLock(inventoryItem);
            },
            child: Text(inventoryItem.locked ? 'ロック解除' : 'ロック'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }
  
  void _showItemActions(InventoryItem inventoryItem) {
    HapticFeedback.mediumImpact();
    // クイックアクションメニューを表示
    _showItemDetails(inventoryItem);
  }
  
  void _showEquipmentSelector(String slot) {
    // 装備可能なアイテムのリストを表示
    final equipableItems = _inventory.where((item) {
      if (item.isEquipped) return false;
      return _canEquipInSlot(item.item.itemType, slot);
    }).toList();
    
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardBackground,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '装備を選択',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: equipableItems.isEmpty
                  ? const Center(
                      child: Text('装備可能なアイテムがありません'),
                    )
                  : ListView.builder(
                      itemCount: equipableItems.length,
                      itemBuilder: (context, index) {
                        final item = equipableItems[index];
                        return ListTile(
                          leading: Text(
                            item.item.iconEmoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                          title: Text(item.item.name),
                          subtitle: Text(item.item.rarity),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.pop(context);
                            _equipItemToSlot(item, slot);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
  
  bool _canEquip(String itemType) {
    return ['weapon', 'armor', 'accessory'].contains(itemType);
  }
  
  bool _canEquipInSlot(String itemType, String slot) {
    switch (slot) {
      case 'main_weapon':
      case 'sub_weapon':
        return itemType == 'weapon';
      case 'armor':
        return itemType == 'armor';
      case 'accessory1':
      case 'accessory2':
        return itemType == 'accessory';
      default:
        return false;
    }
  }
  
  String _getStatLabel(String stat) {
    switch (stat) {
      case 'attack': return '攻撃力';
      case 'defense': return '防御力';
      case 'hp': return 'HP';
      case 'magic': return '魔法力';
      case 'magic_resist': return '魔法防御';
      case 'holy': return '聖属性';
      case 'heal': return '回復量';
      case 'mp_heal': return 'MP回復';
      default: return stat;
    }
  }
  
  Future<void> _equipItem(InventoryItem inventoryItem) async {
    // アイテムタイプに応じたスロットを決定
    String slot;
    switch (inventoryItem.item.itemType) {
      case 'weapon':
        slot = 'main_weapon';
        break;
      case 'armor':
        slot = 'armor';
        break;
      case 'accessory':
        slot = _equippedItems['accessory1'] == null ? 'accessory1' : 'accessory2';
        break;
      default:
        return;
    }
    
    await _equipItemToSlot(inventoryItem, slot);
  }
  
  Future<void> _equipItemToSlot(InventoryItem inventoryItem, String slot) async {
    final success = await InventoryService.equipItem(inventoryItem.id, slot);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${inventoryItem.item.name}を装備しました'),
          backgroundColor: Colors.green,
        ),
      );
      _loadInventory();
    }
  }
  
  Future<void> _unequipItem(InventoryItem inventoryItem) async {
    final success = await InventoryService.unequipItem(inventoryItem.id);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${inventoryItem.item.name}を外しました'),
        ),
      );
      _loadInventory();
    }
  }
  
  Future<void> _sellItem(InventoryItem inventoryItem) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('売却確認'),
        content: Text('${inventoryItem.item.name}を売却しますか？\n売却価格: ${inventoryItem.item.sellPrice}G'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('売却する', style: TextStyle(color: Colors.orange)),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      final success = await InventoryService.sellItem(inventoryItem.id, inventoryItem.quantity);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${inventoryItem.item.name}を売却しました'),
            backgroundColor: Colors.orange,
          ),
        );
        _loadInventory();
      }
    }
  }
  
  Future<void> _toggleLock(InventoryItem inventoryItem) async {
    final success = await InventoryService.toggleItemLock(inventoryItem.id);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(inventoryItem.locked ? 'ロックを解除しました' : 'ロックしました'),
        ),
      );
      _loadInventory();
    }
  }
}