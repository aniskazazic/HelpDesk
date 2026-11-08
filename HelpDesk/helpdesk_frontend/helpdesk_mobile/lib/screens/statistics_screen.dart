import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ticket_badge.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final _provider = TicketProvider();

  TicketStatistics? _stats;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final stats = await _provider.getStatistics();
      if (mounted) {
        setState(() {
          _stats = stats;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      final message = e is ApiClientException
          ? e.message
          : 'Nešto se desilo, molimo pokušajte kasnije.';
      if (_stats == null) setState(() => _errorMessage = message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistika')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFD64545)),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _load,
                child: const Text('Pokušaj ponovo'),
              ),
            ],
          ),
        ),
      );
    }

    final stats = _stats!;

    if (stats.totalTickets == 0) {
      return RefreshIndicator(
        color: AppColors.ink,
        onRefresh: () => _load(silent: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            Icon(Icons.bar_chart_outlined, size: 44, color: AppColors.muted),
            SizedBox(height: 12),
            Center(
              child: Text(
                'Još nema tiketa za prikaz statistike.',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          ],
        ),
      );
    }

    final statusBars = [
      for (final s in TicketStatus.values)
        _BarData(
          label: s.label,
          count: stats.ticketsByStatus[s.value] ?? 0,
          color: statusColor(s),
        ),
    ];
    final priorityBars = [
      for (final p in TicketPriority.values)
        _BarData(
          label: p.label,
          count: stats.ticketsByPriority[p.value] ?? 0,
          color: priorityColor(p),
        ),
    ];

    return RefreshIndicator(
      color: AppColors.ink,
      onRefresh: () => _load(silent: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _buildTotalCard(stats.totalTickets),
          const SizedBox(height: 12),
          _ChartCard(
            title: 'Tiketi po statusu',
            total: stats.totalTickets,
            bars: statusBars,
          ),
          const SizedBox(height: 12),
          _ChartCard(
            title: 'Tiketi po prioritetu',
            total: stats.totalTickets,
            bars: priorityBars,
          ),
        ],
      ),
    );
  }

  Widget _buildTotalCard(int total) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.confirmation_number_outlined,
            size: 18,
            color: AppColors.amber,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Ukupno tiketa',
              style: TextStyle(color: AppColors.muted, fontSize: 14),
            ),
          ),
          Text(
            '$total',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _BarData {
  final String label;
  final int count;
  final Color color;

  const _BarData({
    required this.label,
    required this.count,
    required this.color,
  });
}

class _ChartCard extends StatelessWidget {
  final String title;
  final int total;
  final List<_BarData> bars;

  const _ChartCard({
    required this.title,
    required this.total,
    required this.bars,
  });

  @override
  Widget build(BuildContext context) {
    final maxCount = bars.map((b) => b.count).fold<int>(0, math.max);
    // Cjelobrojni razmak na y osi, da se ne pojavljuju vrijednosti poput 2.5.
    final interval = math.max(1, (maxCount / 5).ceil()).toDouble();
    final maxY =
        (math.max(maxCount, 1) / interval).ceil() * interval + interval;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: interval,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: AppColors.border, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: interval,
                      getTitlesWidget: (value, meta) {
                        if (value % 1 != 0) return const SizedBox.shrink();
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            value.toInt().toString(),
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= bars.length) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            bars[index].label,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppColors.graphite,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final bar = bars[group.x];
                      return BarTooltipItem(
                        '${bar.label}\n${bar.count}',
                        const TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < bars.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: bars[i].count.toDouble(),
                          color: bars[i].color,
                          width: 30,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Divider(color: AppColors.border),
          const SizedBox(height: 6),
          for (final bar in bars) _buildLegendRow(bar),
        ],
      ),
    );
  }

  Widget _buildLegendRow(_BarData bar) {
    final percent = total == 0 ? 0 : (bar.count * 100 / total).round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: bar.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(bar.label, style: const TextStyle(fontSize: 13)),
          ),
          Text(
            '${bar.count}',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 40,
            child: Text(
              '$percent%',
              textAlign: TextAlign.right,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
