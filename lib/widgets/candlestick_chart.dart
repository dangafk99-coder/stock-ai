import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/stock.dart';

class CandlestickChart extends StatefulWidget {
  final List<StockPrice> prices;
  final String symbol;
  final bool isIntraday;

  const CandlestickChart({
    super.key,
    required this.prices,
    required this.symbol,
    this.isIntraday = false,
  });

  @override
  State<CandlestickChart> createState() => _CandlestickChartState();
}

class _CandlestickChartState extends State<CandlestickChart> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.prices.isEmpty) {
      return const Center(child: Text('Không có dữ liệu'));
    }

    // Ensure we have at least 2 points to avoid zero-range/NaN in charts
    final prices = List<StockPrice>.from(widget.prices);
    if (prices.length < 2) {
      final p = prices.first;
      prices.insert(
        0,
        StockPrice(
          date: p.date.subtract(const Duration(days: 1)),
          open: p.open,
          high: p.high,
          low: p.low,
          close: p.close,
          volume: p.volume,
        ),
      );
    }

    return Column(
      children: [
        // Price chart (takes ~75% height)
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: LineChart(
              _createChartData(prices),
              duration: const Duration(milliseconds: 150),
            ),
          ),
        ),
        // Gap
        const SizedBox(height: 8),
        // Volume chart (takes ~25% height)
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: _buildVolumeChart(prices),
          ),
        ),
      ],
    );
  }

  Widget _buildTooltip(List<StockPrice> prices) {
    if (_selectedIndex == null || _selectedIndex! >= prices.length) {
      return const SizedBox.shrink();
    }

    final price = prices[_selectedIndex!];
    final change = price.close - price.open;
    final changePercent = (change / price.open) * 100;
    final isPositive = change >= 0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('dd/MM/yyyy').format(price.date),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildPriceRow('Mở cửa', price.open),
                _buildPriceRow('Cao nhất', price.high),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildPriceRow('Đóng cửa', price.close, isHighlight: true),
                _buildPriceRow('Thấp nhất', price.low),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildVolumeRow('Khối lượng', price.volume),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isPositive ? Colors.green : Colors.red,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${isPositive ? '+' : ''}${changePercent.toStringAsFixed(2)}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow(String label, double value, {bool isHighlight = false}) {
    return Row(
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 13,
          ),
        ),
        Text(
          NumberFormat('#,###').format(value),
          style: TextStyle(
            fontWeight: isHighlight ? FontWeight.bold : FontWeight.normal,
            fontSize: isHighlight ? 14 : 13,
          ),
        ),
      ],
    );
  }

  Widget _buildVolumeRow(String label, double value) {
    return Row(
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 13,
          ),
        ),
        Text(
          _formatVolume(value),
          style: const TextStyle(fontSize: 13),
        ),
      ],
    );
  }

  String _formatVolume(double volume) {
    if (volume >= 1000000) {
      return '${(volume / 1000000).toStringAsFixed(1)}M';
    } else if (volume >= 1000) {
      return '${(volume / 1000).toStringAsFixed(1)}K';
    }
    return volume.toStringAsFixed(0);
  }

  LineChartData _createChartData(List<StockPrice> prices) {
    final spots = <FlSpot>[];
    final minPrice = prices.map((p) => p.low).reduce((a, b) => a < b ? a : b);
    final maxPrice = prices.map((p) => p.high).reduce((a, b) => a > b ? a : b);
    final priceRange = (maxPrice - minPrice).abs();
    final padding = (priceRange == 0)
        ? (minPrice.abs() * 0.05 + 1) // ensure non-zero padding
        : priceRange * 0.1;

    // Create candlestick bars
    final candlestickBars = <CandlestickGroup>[];
    
    for (int i = 0; i < prices.length; i++) {
      final price = prices[i];
      spots.add(FlSpot(i.toDouble(), price.close));
      
      candlestickBars.add(
        CandlestickGroup(
          x: i,
          high: price.high,
          low: price.low,
          open: price.open,
          close: price.close,
        ),
      );
    }

    return LineChartData(
      minY: minPrice - padding,
      maxY: maxPrice + padding,
      minX: 0,
      maxX: prices.length.toDouble() - 1 <= 0 ? 1 : prices.length.toDouble() - 1,
      lineTouchData: LineTouchData(
        enabled: true,
        touchCallback: (FlTouchEvent event, LineTouchResponse? response) {
          if (response != null && response.lineBarSpots != null && response.lineBarSpots!.isNotEmpty) {
            setState(() {
              _selectedIndex = response.lineBarSpots!.first.x.toInt();
            });
          }
        },
        getTouchedSpotIndicator: (LineChartBarData barData, List<int> spotIndexes) {
          return spotIndexes.map((index) {
            return TouchedSpotIndicatorData(
              const FlLine(color: Colors.blue, strokeWidth: 2),
              FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) {
                  return FlDotCirclePainter(
                    radius: 6,
                    color: Colors.white,
                    strokeWidth: 3,
                    strokeColor: Colors.blue,
                  );
                },
              ),
            );
          }).toList();
        },
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (touchedSpot) => Colors.transparent,
        ),
      ),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: Colors.grey.shade300,
            strokeWidth: 1,
          );
        },
      ),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 60,
            getTitlesWidget: (value, meta) {
              return Text(
                NumberFormat.compact().format(value),
                style: const TextStyle(fontSize: 11),
              );
            },
          ),
        ),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: widget.isIntraday
                ? (prices.length > 30 ? prices.length / 6 : 6)
                : (prices.length > 30 ? prices.length / 5 : 7),
            getTitlesWidget: (value, meta) {
              final index = value.toInt();
              if (index < 0 || index >= prices.length) {
                return const Text('');
              }
              final dt = prices[index].date;
              final label = widget.isIntraday ? DateFormat('HH:mm').format(dt) : DateFormat('dd/MM').format(dt);
              return Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 10),
                ),
              );
            },
          ),
        ),
      ),
      borderData: FlBorderData(
        show: true,
        border: Border.all(color: Colors.grey.shade300),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: false,
          color: Colors.blue,
          barWidth: 2,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            color: Colors.blue.withValues(alpha: 0.1),
          ),
        ),
      ],
      // Custom painter for candlesticks
      extraLinesData: ExtraLinesData(
        verticalLines: _buildCandlesticks(candlestickBars),
      ),
    );
  }

  List<VerticalLine> _buildCandlesticks(List<CandlestickGroup> bars) {
    return bars.map((bar) {
      final isPositive = bar.close >= bar.open;
      final color = isPositive ? Colors.green : Colors.red;
      
      return VerticalLine(
        x: bar.x.toDouble(),
        color: color,
        strokeWidth: 8,
        dashArray: null,
      );
    }).toList();
  }

  Widget _buildVolumeChart(List<StockPrice> prices) {
    final maxVolumeRaw = prices.map((p) => p.volume).reduce((a, b) => a > b ? a : b);
    final maxVolume = maxVolumeRaw <= 0 ? 1.0 : maxVolumeRaw;
    final groups = <BarChartGroupData>[];
    for (int i = 0; i < prices.length; i++) {
      final p = prices[i];
      final isPositive = p.close >= p.open;
      final color = isPositive ? Colors.green : Colors.red;
      final value = p.volume / maxVolume * 100.0; // normalize to 0-100 for visual
      groups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: value,
              width: 3,
              borderRadius: BorderRadius.zero,
              color: color.withValues(alpha: 0.7),
            ),
          ],
        ),
      );
    }

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceBetween,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        barGroups: groups,
        maxY: 100,
      ),
      swapAnimationDuration: const Duration(milliseconds: 150),
    );
  }
}

class CandlestickGroup {
  final int x;
  final double high;
  final double low;
  final double open;
  final double close;

  CandlestickGroup({
    required this.x,
    required this.high,
    required this.low,
    required this.open,
    required this.close,
  });
}
