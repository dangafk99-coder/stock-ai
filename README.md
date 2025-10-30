# 📈 Stock Prophet VN

> **Ứng dụng dự báo chứng khoán Việt Nam sử dụng AI và phân tích kỹ thuật**

Ứng dụng mobile native miễn phí để theo dõi và dự báo xu hướng 30 mã cổ phiếu VN30 hàng đầu với công nghệ AI LSTM và phân tích kỹ thuật chuyên nghiệp.

![Flutter](https://img.shields.io/badge/Flutter-3.24.5-blue)
![Dart](https://img.shields.io/badge/Dart-3.5.4-blue)
![TensorFlow](https://img.shields.io/badge/TensorFlow-2.10+-orange)
![License](https://img.shields.io/badge/License-MIT-green)

## ✨ Tính năng chính

### 📊 **Dữ liệu thời gian thực**
- Theo dõi 30 mã VN30 hàng đầu
- Cập nhật giá và khối lượng theo thời gian thực
- Biểu đồ nến (candlestick) mượt mà với fl_chart
- Hỗ trợ offline với Hive caching

### 🧠 **AI Dự báo thông minh**
- **LSTM Deep Learning** model để dự đoán xu hướng
- Phân loại 3 tín hiệu: **MUA / GIỮ / BÁN**
- Độ tin cậy từ 0-100% cho mỗi dự báo
- Giá mục tiêu dựa trên AI analysis

### 📈 **Phân tích kỹ thuật chuyên nghiệp**
- **RSI** (Relative Strength Index)
- **MACD** (Moving Average Convergence Divergence)
- **EMA** (Exponential Moving Average)
- **Bollinger Bands**
- **Williams %R**
- Tín hiệu tự động: Quá mua / Quá bán

### 🚀 **Hiệu suất cao**
- **100% Native** Flutter performance
- **Offline-first** architecture
- **Smart caching** với Hive
- **Free-tier** deployment (Cloudflare + Supabase)
- **Cross-platform** (Android + iOS + Web)

## 🚀 Cài đặt & Chạy

### 1. **Clone dự án**
```bash
git clone https://github.com/yourusername/stock-prophet-vn.git
cd stock-prophet-vn
```

### 2. **Cài đặt Flutter dependencies**
```bash
flutter pub get
flutter packages pub run build_runner build
```

### 3. **Chạy app**
```bash
# Web
flutter run -d chrome

# Android (cần Android Studio + emulator)
flutter run -d android

# iOS (cần Xcode + simulator - chỉ macOS)
flutter run -d ios
```

### 4. **AI Training (Optional)**
```bash
cd ai_training
pip install -r requirements.txt
python data_collector.py
python stock_predictor_trainer.py
```

## 🛠 Tech Stack

### **Frontend (Flutter)**
- **Framework**: Flutter 3.24.5
- **Language**: Dart 3.5.4
- **State Management**: Riverpod
- **Charts**: fl_chart
- **Local Storage**: Hive
- **HTTP**: Dio + http
- **AI**: tflite_flutter

### **Backend (Serverless)**
- **API Layer**: Cloudflare Workers
- **Database**: Supabase (optional)
- **Cache**: Hive (local-first)
- **Auth**: Supabase Auth (optional)

### **AI/ML Pipeline**
- **Framework**: TensorFlow 2.10+
- **Models**: LSTM, GRU
- **Preprocessing**: pandas, numpy, scikit-learn
- **Deployment**: TensorFlow Lite
- **Training Data**: Vietnamese stock APIs

## 🛡 Disclaimer

⚠️ **Cảnh báo đầu tư**: 

Ứng dụng này chỉ mang tính chất tham khảo và giáo dục. Dự báo AI không phải lời khuyên đầu tư. Thị trường chứng khoán luôn có rủi ro. Người dùng cần tự nghiên cứu và chịu trách nhiệm về quyết định đầu tư của mình.

- ✅ Sử dụng như công cụ hỗ trợ phân tích
- ✅ Kết hợp với nghiên cứu cá nhân
- ❌ Không đầu tư dựa 100% vào AI
- ❌ Không đầu tư vượt khả năng tài chính

## 📄 License

Dự án này được phát hành dưới MIT License.

---

<div align="center">

**⭐ Nếu dự án hữu ích, hãy cho chúng tôi một star! ⭐**

Made with ❤️ in Vietnam 🇻🇳

**Stock Prophet VN** - *Dự báo thông minh, đầu tư hiệu quả*

</div>
