import 'package:intl/intl.dart';
// import '../models/portfolio.dart'; // TODO: Portfolio model not implemented yet

class ExportService {
  /// Export portfolio to CSV format
  /// TODO: Implement when Portfolio model is available
  static String exportPortfolioToCSV(dynamic portfolio) {
    final buffer = StringBuffer();

    // Header
    buffer.writeln('DANH MỤ ĐẦU TƯ - Stock Prophet VN');
    buffer.writeln('Ngày xuất: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}');
    buffer.writeln('');

    // Portfolio summary
    buffer.writeln('TÓM TẮT DANH MỤ');
    buffer.writeln('Tổng giá trị đầu tư,${portfolio.totalInvested.toStringAsFixed(2)}');
    buffer.writeln('Giá trị hiện tại,${portfolio.totalValue.toStringAsFixed(2)}');
    buffer.writeln('Lợi nhuận/Lỗ,${portfolio.totalProfit.toStringAsFixed(2)}');
    buffer.writeln('Tỷ lệ lợi nhuận,${portfolio.profitPercent.toStringAsFixed(2)}%');
    buffer.writeln('');

    // Holdings
    buffer.writeln('CHI TIẾT CÁC CỔ PHIẾU');
    buffer.writeln('Mã,Tên,Số lượng,Giá mua,Giá hiện tại,Giá trị,Lợi nhuận,Tỷ lệ');

    for (final holding in portfolio.holdings) {
      final profit = (holding.currentPrice - holding.buyPrice) * holding.quantity;
      final profitPercent =
          ((holding.currentPrice - holding.buyPrice) / holding.buyPrice) * 100;
      final value = holding.currentPrice * holding.quantity;

      buffer.writeln(
        '${holding.symbol},'
        '${holding.name},'
        '${holding.quantity},'
        '${holding.buyPrice.toStringAsFixed(2)},'
        '${holding.currentPrice.toStringAsFixed(2)},'
        '${value.toStringAsFixed(2)},'
        '${profit.toStringAsFixed(2)},'
        '${profitPercent.toStringAsFixed(2)}%',
      );
    }

    return buffer.toString();
  }

  /// Export portfolio to detailed CSV with transactions
  /// TODO: Implement when Portfolio model is available
  static String exportPortfolioWithTransactionsToCSV(dynamic portfolio) {
    final buffer = StringBuffer();

    // Header
    buffer.writeln('DANH MỤ ĐẦU TƯ - CHI TIẾT GIAO DỊCH');
    buffer.writeln('Ngày xuất: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}');
    buffer.writeln('');

    // Portfolio summary
    buffer.writeln('TÓM TẮT');
    buffer.writeln('Tổng giá trị đầu tư,${portfolio.totalInvested.toStringAsFixed(2)}');
    buffer.writeln('Giá trị hiện tại,${portfolio.totalValue.toStringAsFixed(2)}');
    buffer.writeln('Lợi nhuận/Lỗ,${portfolio.totalProfit.toStringAsFixed(2)}');
    buffer.writeln('');

    // Holdings with transactions
    for (final holding in portfolio.holdings) {
      buffer.writeln('MÃ: ${holding.symbol} - ${holding.name}');
      buffer.writeln('Ngày,Loại,Số lượng,Giá,Tổng tiền');

      if (holding.transactions.isNotEmpty) {
        for (final transaction in holding.transactions) {
          buffer.writeln(
            '${DateFormat('dd/MM/yyyy').format(transaction.date)},'
            '${transaction.type},'
            '${transaction.quantity},'
            '${transaction.price.toStringAsFixed(2)},'
            '${(transaction.quantity * transaction.price).toStringAsFixed(2)}',
          );
        }
      }

      final profit = (holding.currentPrice - holding.buyPrice) * holding.quantity;
      final profitPercent =
          ((holding.currentPrice - holding.buyPrice) / holding.buyPrice) * 100;

      buffer.writeln('');
      buffer.writeln('Giá hiện tại,${holding.currentPrice.toStringAsFixed(2)}');
      buffer.writeln('Lợi nhuận/Lỗ,${profit.toStringAsFixed(2)}');
      buffer.writeln('Tỷ lệ,${profitPercent.toStringAsFixed(2)}%');
      buffer.writeln('');
    }

    return buffer.toString();
  }

  /// Export holdings to simple CSV
  static String exportHoldingsToCSV(List<dynamic> holdings) {
    final buffer = StringBuffer();

    // Header
    buffer.writeln('Mã cổ phiếu,Tên,Số lượng,Giá mua,Giá hiện tại,Giá trị,Lợi nhuận,Tỷ lệ %');

    // Data
    for (final holding in holdings) {
      final profit = (holding.currentPrice - holding.buyPrice) * holding.quantity;
      final profitPercent =
          ((holding.currentPrice - holding.buyPrice) / holding.buyPrice) * 100;
      final value = holding.currentPrice * holding.quantity;

      buffer.writeln(
        '${holding.symbol},'
        '${holding.name},'
        '${holding.quantity},'
        '${holding.buyPrice.toStringAsFixed(2)},'
        '${holding.currentPrice.toStringAsFixed(2)},'
        '${value.toStringAsFixed(2)},'
        '${profit.toStringAsFixed(2)},'
        '${profitPercent.toStringAsFixed(2)}',
      );
    }

    return buffer.toString();
  }

  /// Get CSV file name with timestamp
  static String getCSVFileName(String prefix) {
    final now = DateTime.now();
    final dateStr = DateFormat('ddMMyyyy_HHmmss').format(now);
    return '${prefix}_$dateStr.csv';
  }

  /// Get PDF file name with timestamp
  static String getPDFFileName(String prefix) {
    final now = DateTime.now();
    final dateStr = DateFormat('ddMMyyyy_HHmmss').format(now);
    return '${prefix}_$dateStr.pdf';
  }

  /// Get MIME type for CSV
  static String getCSVMimeType() => 'text/csv';

  /// Get MIME type for PDF
  static String getPDFMimeType() => 'application/pdf';
}
