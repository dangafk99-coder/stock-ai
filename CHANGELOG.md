# Changelog - Stock Prophet VN

Tất cả các thay đổi quan trọng của dự án sẽ được ghi lại ở đây.

---

## [Unreleased] - 2025-10-27

### ✨ Tính năng mới

#### 🕒 Timeframes & Volume Bars
- Thêm lựa chọn timeframe: 1D/1W/1M/3M/6M/1Y
- Cache lịch sử giá theo timeframe
- Biểu đồ volume dưới biểu đồ giá
- Files: `lib/providers/stock_providers.dart`, `lib/models/timeframe.dart`, `lib/widgets/candlestick_chart.dart`

#### 🔔 Price Alerts + Notifications
- Tạo/quản lý cảnh báo theo giá/ phần trăm thay đổi
- Lưu trữ local bằng Hive (prefs)
- Thông báo trong-app (SnackBar) + hệ thống (local notifications)
- Files: `lib/models/alert_rule.dart`, `lib/providers/alerts_provider.dart`, `lib/services/notification_service.dart`, `lib/screens/stock_detail_screen.dart`

#### 📰 News Integration (Serverless)
- Thêm endpoint `GET /api/news?symbol=XXX` trên Cloudflare Worker (parse Google News RSS)
- App gọi API thật khi `USE_REAL_API=true`, fallback mock khi lỗi
- Files: `cloudflare-worker/index.js`, `lib/services/news_service.dart`, `lib/widgets/news_list_widget.dart`

#### 💼 Portfolio Management
- Lưu danh mục local: symbol, số lượng, giá vốn
- Tính P/L realtime theo giá hiện tại, chỉnh sửa/xóa holdings
- Màn hình Danh mục và thêm từ trang chi tiết mã
- Files: `lib/models/portfolio.dart`, `lib/providers/portfolio_provider.dart`, `lib/screens/portfolio_screen.dart`, `lib/screens/stock_list_screen.dart`, `lib/screens/stock_detail_screen.dart`

#### 📊 **Candlestick Chart Widget**
- Biểu đồ nến (candlestick) tương tác với fl_chart
- Hiển thị tooltip chi tiết khi chạm vào điểm dữ liệu
- Thông tin OHLC (Open, High, Low, Close) đầy đủ
- Khối lượng giao dịch và % thay đổi giá
- Auto-scale theo dữ liệu
- Location: `lib/widgets/candlestick_chart.dart`

#### 📈 **Technical Analysis Service**
- **RSI** (Relative Strength Index) - 14 periods
- **MACD** (Moving Average Convergence Divergence)
  - MACD Line, Signal Line, Histogram
  - EMA 12, EMA 26
- **Bollinger Bands** (20-period, ±2 std dev)
  - Upper, Middle, Lower bands
- **Williams %R** (14 periods)
- **SMA** (Simple Moving Average) - 5 & 20 periods
- Auto signal generation (BUY/SELL/HOLD)
- Location: `lib/services/technical_analysis_service.dart`

#### 🤖 **AI Prediction Service**
- Tích hợp TensorFlow Lite
- Load model LSTM/GRU trained
- Feature preparation (15 features):
  - Price data (close, volume)
  - Technical indicators (RSI, MACD, EMA, Bollinger)
  - Price changes (1d, 5d)
- Prediction với 3 labels:
  - **BUY** (confidence 0-100%)
  - **SELL** (confidence 0-100%)
  - **HOLD** (confidence 0-100%)
- Target price calculation
- Detailed explanation generation
- Location: `lib/services/ai_prediction_service.dart`

#### 🎨 **Theme System**
- **Light Theme** - Modern & clean
- **Dark Theme** - OLED-friendly với màu đen thuần
- Auto switch theo system settings
- Custom colors:
  - Primary: Blue 700
  - Secondary: Blue 400
  - Success: Green (Buy)
  - Danger: Red (Sell)
  - Warning: Orange (Hold)
- Material 3 design
- Consistent UI components
- Location: `lib/config/app_theme.dart`

#### 🔍 **Search & Filter**
- **Search Bar**
  - Tìm kiếm theo symbol hoặc tên công ty
  - Real-time filtering
  - Clear button
- **Filter Chips**
  - Tất cả
  - Danh sách theo dõi (Watchlist)
  - Tăng giá mạnh (Top Gainers)
  - Giảm giá mạnh (Top Losers)
- Auto-sort theo filter mode
- Empty state handling
- Location: `lib/screens/stock_list_screen.dart`

#### 🌐 **Cloudflare Worker API**
- Serverless API deployment
- Multiple data sources với fallback:
  1. SSI iBoard API (Primary)
  2. Fireant API (Secondary)
  3. Mock Data (Fallback)
- Endpoints:
  - `GET /api/stocks` - All VN30
  - `GET /api/stock-detail?symbol=X` - Stock detail
  - `GET /api/stock-history?symbol=X&days=60` - Price history
- CORS enabled
- Error handling & logging
- Location: `cloudflare-worker/index.js`

#### 📱 **Stock Detail Screen Enhancement**
- Sử dụng Candlestick Chart mới
- Tích hợp Technical Indicators Widget
- Tích hợp AI Prediction Widget
- Responsive layout
- Pull-to-refresh
- Location: `lib/screens/stock_detail_screen.dart`

### 🔧 Cải thiện

- **main.dart**: Apply theme system với dark mode support
- **Stock List Screen**: Convert sang StatefulWidget để support search/filter state
- **Code Organization**: Tách theme configuration ra file riêng

### 📝 Documentation

- **README.md**: Cập nhật đầy đủ features và tech stack
- **cloudflare-worker/README.md**: Hướng dẫn deployment chi tiết
- **CHANGELOG.md**: Tracking tất cả thay đổi

---

## [1.0.0] - Initial Release

### ✨ Core Features

- VN30 stock list display
- Real-time price updates (mock data)
- Stock detail view
- Basic chart visualization
- Watchlist functionality
- Hive caching for offline support
- Riverpod state management
- Material Design UI

### 📦 Dependencies

```yaml
flutter: 3.24.5
dart: 3.5.4
flutter_riverpod: 2.4.9
fl_chart: 0.68.0
hive: 2.2.3
dio: 5.4.0
tflite_flutter: 0.10.4
intl: 0.19.0
```

### 🏗️ Project Structure

```
lib/
├── config/          # App configuration
│   └── app_theme.dart
├── models/          # Data models
│   ├── stock.dart
│   └── stock.g.dart
├── providers/       # Riverpod providers
│   └── stock_providers.dart
├── screens/         # UI screens
│   ├── splash_screen.dart
│   ├── stock_list_screen.dart
│   └── stock_detail_screen.dart
├── services/        # Business logic
│   ├── stock_service.dart
│   ├── cache_service.dart
│   ├── ai_prediction_service.dart
│   └── technical_analysis_service.dart
├── widgets/         # Reusable widgets
│   ├── candlestick_chart.dart
│   ├── technical_indicators_widget.dart
│   ├── ai_prediction_widget.dart
│   └── offline_banner.dart
└── main.dart
```

---

## 🚀 Next Steps

### Planned Features

- [ ] Portfolio management
- [ ] Price alerts & notifications
- [ ] News integration
- [ ] Multiple timeframes (1D, 1W, 1M, 1Y)
- [ ] Volume analysis
- [ ] Export data to CSV/Excel
- [ ] Share stock analysis
- [ ] User authentication
- [ ] Supabase backend integration
- [ ] Real-time WebSocket updates
- [ ] Advanced chart types (Heikin Ashi, Renko)
- [ ] Backtesting strategy
- [ ] Social features (follow traders)

### Improvements

- [ ] Optimize AI model size
- [ ] Improve chart performance
- [ ] Add more technical indicators
- [ ] Better error handling
- [ ] Unit & integration tests
- [ ] CI/CD pipeline
- [ ] App analytics
- [ ] Crash reporting

---

## 📄 License

MIT License - See LICENSE file for details

---

**Made with ❤️ in Vietnam 🇻🇳**
