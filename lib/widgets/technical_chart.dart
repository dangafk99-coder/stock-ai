import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/stock.dart';
import '../services/technical_analysis_service.dart';

class TechnicalChart extends StatefulWidget {
  final List<StockPrice> prices;
  final String symbol;

  const TechnicalChart({
    super.key,
    required this.prices,
    required this.symbol,
  });

  @override
  State<TechnicalChart> createState() => _TechnicalChartState();
}

class _TechnicalChartState extends State<TechnicalChart> {
  late List<double> _rsiValues;
  late List<double> _macdValues;
  late List<double> _macdSignalValues;
  late List<double> _bollingerUpper;
  late List<double> _bollingerLower;
  late List<double> _bollingerMiddle;

  bool _showRSI = true;
  bool _showMACD = false;
  bool _showBollinger = false;

  @override
  void initState() {
    super.initState();
    _calculateIndicators();
  }

  void _calculateIndicators() {
    // Calculate RSI
    _rsiValues = TechnicalAnalysisService.calculateRSIValues(widget.prices);

    // Calculate MACD
    final macdData = TechnicalAnalysisService.calculateMACDValues(widget.prices);
    _macdValues = macdData['macd'] ?? [];
    _macdSignalValues = macdData['signal'] ?? [];

    // Calculate Bollinger Bands
    final bbData = TechnicalAnalysisService.calculateBollingerBands(widget.prices);
    _bollingerUpper = bbData['upper'] ?? [];
    _bollingerMiddle = bbData['middle'] ?? [];
    _bollingerLower = bbData['lower'] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    if (widget.prices.isEmpty) {
      return const Center(child: Text('Không có dữ liệu'));
    }

    return Column(
      children: [
        // Indicator toggle buttons
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              FilterChip(
                label: const Text('RSI'),
                selected: _showRSI,
                onSelected: (value) {
                  setState(() => _showRSI = value);
                },
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('MACD'),
                selected: _showMACD,
                onSelected: (value) {
                  setState(() => _showMACD = value);
                },
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Bollinger'),
                selected: _showBollinger,
                onSelected: (value) {
                  setState(() => _showBollinger = value);
                },
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Price chart with indicators
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: _buildChart(),
          ),
        ),
      ],
    );
  }

  Widget _buildChart() {
    final prices = widget.prices;
    final closes = prices.map((p) => p.close).toList();

    // Prepare chart data
    final spots = <FlSpot>[];
    for (int i = 0; i < closes.length; i++) {
      spots.add(FlSpot(i.toDouble(), closes[i]));
    }

    // Get price range for Y axis
    final minPrice = closes.reduce((a, b) => a < b ? a : b);
    final maxPrice = closes.reduce((a, b) => a > b ? a : b);
    final priceRange = maxPrice - minPrice;

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: priceRange / 4,
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: (prices.length / 6).ceil().toDouble(),
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < prices.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      DateFormat('MM/dd').format(prices[index].date),
                      style: const TextStyle(fontSize: 10),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toStringAsFixed(0),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: true),
        minX: 0,
        maxX: (prices.length - 1).toDouble(),
        minY: minPrice - (priceRange * 0.1),
        maxY: maxPrice + (priceRange * 0.1),
        lineBarsData: [
          // Price line
          LineChartBarData(
            spots: spots,
            isCurved: false,
            color: Colors.blue,
            barWidth: 2,
            dotData: const FlDotData(show: false),
          ),
          // Bollinger Upper band
          if (_showBollinger)
            LineChartBarData(
              spots: List.generate(
                _bollingerUpper.length,
                (i) => FlSpot(i.toDouble(), _bollingerUpper[i]),
              ),
              color: Colors.green.withOpacity(0.5),
              barWidth: 1,
              dotData: const FlDotData(show: false),
              dashArray: [5, 5],
            ),
          // Bollinger Lower band
          if (_showBollinger)
            LineChartBarData(
              spots: List.generate(
                _bollingerLower.length,
                (i) => FlSpot(i.toDouble(), _bollingerLower[i]),
              ),
              color: Colors.red.withOpacity(0.5),
              barWidth: 1,
              dotData: const FlDotData(show: false),
              dashArray: [5, 5],
            ),
        ],
      ),
    );
  }
}
