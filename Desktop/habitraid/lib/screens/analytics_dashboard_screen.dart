import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:table_calendar/table_calendar.dart';
import 'dart:math' as math;
import '../theme/game_theme.dart';
import '../services/habit_service.dart';

// データ分析ダッシュボード画面
class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() => _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  
  // カレンダー関連
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, int> _habitCompletionData = {};
  
  // グラフデータ
  List<FlSpot> _weeklyProgressData = [];
  List<FlSpot> _monthlyProgressData = [];
  Map<String, double> _categoryCompletionRates = {};
  
  // 統計データ
  int _totalCompletions = 0;
  int _currentStreak = 0;
  int _longestStreak = 0;
  double _averageCompletionRate = 0;
  String _mostProductiveTime = '';
  String _bestCategory = '';
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAnalyticsData();
  }
  
  Future<void> _loadAnalyticsData() async {
    // TODO: 実際のデータ取得処理
    _generateSampleData();
    setState(() {});
  }
  
  void _generateSampleData() {
    // ヒートマップ用データ
    final now = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final date = now.subtract(Duration(days: i));
      final normalizedDate = DateTime(date.year, date.month, date.day);
      _habitCompletionData[normalizedDate] = math.Random().nextInt(10);
    }
    
    // 週次進捗データ
    _weeklyProgressData = List.generate(7, (index) {
      return FlSpot(index.toDouble(), 50 + math.Random().nextDouble() * 50);
    });
    
    // 月次進捗データ
    _monthlyProgressData = List.generate(30, (index) {
      return FlSpot(index.toDouble(), 40 + math.Random().nextDouble() * 60);
    });
    
    // カテゴリ別達成率
    _categoryCompletionRates = {
      '運動': 0.75,
      '学習': 0.82,
      '健康': 0.68,
      '仕事': 0.91,
      '趣味': 0.45,
    };
    
    // 統計データ
    _totalCompletions = 342;
    _currentStreak = 12;
    _longestStreak = 28;
    _averageCompletionRate = 0.73;
    _mostProductiveTime = '朝 6:00 - 9:00';
    _bestCategory = '仕事';
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GameTheme.darkBackground,
      appBar: AppBar(
        title: const Text(
          'Analytics Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: GameTheme.darkPurple,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: GameTheme.primaryGold,
          tabs: const [
            Tab(icon: Icon(Icons.calendar_month), text: 'ヒートマップ'),
            Tab(icon: Icon(Icons.show_chart), text: 'グラフ'),
            Tab(icon: Icon(Icons.pie_chart), text: 'カテゴリ'),
            Tab(icon: Icon(Icons.insights), text: '統計'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHeatMapTab(),
          _buildProgressGraphTab(),
          _buildCategoryAnalysisTab(),
          _buildStatisticsTab(),
        ],
      ),
    );
  }
  
  // ヒートマップタブ
  Widget _buildHeatMapTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // タイトル
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  GameTheme.darkPurple.withOpacity(0.8),
                  Colors.black.withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: GameTheme.primaryGold.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.local_fire_department, color: GameTheme.primaryGold),
                const SizedBox(width: 8),
                Text(
                  '${_currentStreak}日連続達成中！',
                  style: TextStyle(
                    color: GameTheme.primaryGold,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          
          // カレンダーヒートマップ
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TableCalendar(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              calendarFormat: _calendarFormat,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              eventLoader: (day) {
                final count = _habitCompletionData[DateTime(day.year, day.month, day.day)] ?? 0;
                return List.generate(count, (index) => 'habit');
              },
              startingDayOfWeek: StartingDayOfWeek.monday,
              calendarStyle: CalendarStyle(
                outsideDaysVisible: false,
                weekendTextStyle: const TextStyle(color: Colors.white70),
                defaultTextStyle: const TextStyle(color: Colors.white),
                selectedTextStyle: const TextStyle(color: Colors.black),
                todayTextStyle: const TextStyle(color: Colors.black),
                selectedDecoration: BoxDecoration(
                  color: GameTheme.primaryGold,
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: GameTheme.primaryGold.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
              ),
              headerStyle: const HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
                titleTextStyle: TextStyle(color: Colors.white, fontSize: 18),
                leftChevronIcon: Icon(Icons.chevron_left, color: Colors.white),
                rightChevronIcon: Icon(Icons.chevron_right, color: Colors.white),
              ),
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, day, events) {
                  if (events.isEmpty) return null;
                  
                  final intensity = math.min(events.length / 10.0, 1.0);
                  final color = Color.lerp(
                    Colors.green.shade900,
                    Colors.green.shade300,
                    intensity,
                  );
                  
                  return Positioned(
                    bottom: 1,
                    child: Container(
                      width: 35,
                      height: 35,
                      decoration: BoxDecoration(
                        color: color?.withOpacity(0.6),
                        shape: BoxShape.circle,
                      ),
                    ),
                  );
                },
              ),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
            ),
          ),
          const SizedBox(height: 20),
          
          // 凡例
          _buildHeatmapLegend(),
        ],
      ),
    );
  }
  
  Widget _buildHeatmapLegend() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('少ない', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(width: 8),
          ...List.generate(5, (index) {
            final intensity = index / 4;
            final color = Color.lerp(
              Colors.green.shade900,
              Colors.green.shade300,
              intensity,
            );
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
          const SizedBox(width: 8),
          const Text('多い', style: TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
  
  // 進捗グラフタブ
  Widget _buildProgressGraphTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // 週次グラフ
          _buildLineChart(
            title: '週間達成率',
            data: _weeklyProgressData,
            gradientColors: [Colors.blue, Colors.cyan],
            period: 'week',
          ),
          const SizedBox(height: 20),
          
          // 月次グラフ
          _buildLineChart(
            title: '月間達成率',
            data: _monthlyProgressData,
            gradientColors: [Colors.purple, Colors.pink],
            period: 'month',
          ),
        ],
      ),
    );
  }
  
  Widget _buildLineChart({
    required String title,
    required List<FlSpot> data,
    required List<Color> gradientColors,
    required String period,
  }) {
    return Container(
      height: 250,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: GameTheme.primaryGold.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  horizontalInterval: 20,
                  verticalInterval: period == 'week' ? 1 : 5,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.white10,
                      strokeWidth: 1,
                    );
                  },
                  getDrawingVerticalLine: (value) {
                    return FlLine(
                      color: Colors.white10,
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: period == 'week' ? 1 : 5,
                      getTitlesWidget: (value, meta) {
                        String text = '';
                        if (period == 'week') {
                          const days = ['月', '火', '水', '木', '金', '土', '日'];
                          if (value.toInt() < days.length) {
                            text = days[value.toInt()];
                          }
                        } else {
                          text = '${value.toInt() + 1}';
                        }
                        return Text(
                          text,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 20,
                      reservedSize: 35,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '${value.toInt()}%',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: Colors.white10),
                ),
                minX: 0,
                maxX: period == 'week' ? 6 : 29,
                minY: 0,
                maxY: 100,
                lineBarsData: [
                  LineChartBarData(
                    spots: data,
                    isCurved: true,
                    gradient: LinearGradient(colors: gradientColors),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: Colors.white,
                          strokeWidth: 2,
                          strokeColor: gradientColors[0],
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: gradientColors
                            .map((color) => color.withOpacity(0.3))
                            .toList(),
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  // カテゴリ分析タブ
  Widget _buildCategoryAnalysisTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // レーダーチャート
          _buildRadarChart(),
          const SizedBox(height: 20),
          
          // カテゴリ別詳細
          _buildCategoryDetails(),
        ],
      ),
    );
  }
  
  Widget _buildRadarChart() {
    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text(
            'カテゴリ別達成率',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: RadarChart(
              RadarChartData(
                dataSets: [
                  RadarDataSet(
                    fillColor: GameTheme.primaryGold.withOpacity(0.3),
                    borderColor: GameTheme.primaryGold,
                    borderWidth: 2,
                    dataEntries: _categoryCompletionRates.values
                        .map((value) => RadarEntry(value: value * 100))
                        .toList(),
                  ),
                ],
                radarBackgroundColor: Colors.transparent,
                borderData: FlBorderData(show: false),
                radarBorderData: BorderSide(color: Colors.white30),
                titlePositionPercentageOffset: 0.2,
                titleTextStyle: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
                getTitle: (index, angle) {
                  final categories = _categoryCompletionRates.keys.toList();
                  return RadarChartTitle(
                    text: categories[index],
                    angle: angle,
                  );
                },
                tickCount: 4,
                ticksTextStyle: const TextStyle(
                  color: Colors.white30,
                  fontSize: 10,
                ),
                tickBorderData: BorderSide(color: Colors.white10),
                gridBorderData: BorderSide(color: Colors.white10),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildCategoryDetails() {
    return Column(
      children: _categoryCompletionRates.entries.map((entry) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                GameTheme.darkPurple.withOpacity(0.3),
                Colors.black.withOpacity(0.3),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: GameTheme.primaryGold.withOpacity(0.2),
            ),
          ),
          child: Row(
            children: [
              // アイコン
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: GameTheme.primaryGold.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _getCategoryIcon(entry.key),
                  color: GameTheme.primaryGold,
                ),
              ),
              const SizedBox(width: 16),
              
              // カテゴリ名と達成率
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.key,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: entry.value,
                        minHeight: 8,
                        backgroundColor: Colors.white10,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _getCategoryColor(entry.value),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              
              // パーセンテージ
              Text(
                '${(entry.value * 100).toInt()}%',
                style: TextStyle(
                  color: _getCategoryColor(entry.value),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
  
  IconData _getCategoryIcon(String category) {
    switch (category) {
      case '運動':
        return Icons.fitness_center;
      case '学習':
        return Icons.school;
      case '健康':
        return Icons.favorite;
      case '仕事':
        return Icons.work;
      case '趣味':
        return Icons.palette;
      default:
        return Icons.category;
    }
  }
  
  Color _getCategoryColor(double value) {
    if (value >= 0.8) return Colors.green;
    if (value >= 0.6) return Colors.yellow;
    if (value >= 0.4) return Colors.orange;
    return Colors.red;
  }
  
  // 統計タブ
  Widget _buildStatisticsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // 概要カード
          _buildStatCard(
            title: '総完了数',
            value: '$_totalCompletions',
            icon: Icons.check_circle,
            color: Colors.green,
          ),
          _buildStatCard(
            title: '現在の連続日数',
            value: '$_currentStreak日',
            icon: Icons.local_fire_department,
            color: Colors.orange,
          ),
          _buildStatCard(
            title: '最長連続記録',
            value: '$_longestStreak日',
            icon: Icons.emoji_events,
            color: GameTheme.primaryGold,
          ),
          _buildStatCard(
            title: '平均達成率',
            value: '${(_averageCompletionRate * 100).toInt()}%',
            icon: Icons.trending_up,
            color: Colors.blue,
          ),
          _buildStatCard(
            title: '最も生産的な時間',
            value: _mostProductiveTime,
            icon: Icons.access_time,
            color: Colors.purple,
          ),
          _buildStatCard(
            title: '得意なカテゴリ',
            value: _bestCategory,
            icon: Icons.star,
            color: Colors.amber,
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withOpacity(0.2),
            Colors.black.withOpacity(0.5),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.5),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 32),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}