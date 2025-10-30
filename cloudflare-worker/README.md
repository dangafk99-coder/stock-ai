# Stock Prophet VN - Cloudflare Worker API

API serverless để lấy dữ liệu chứng khoán Việt Nam, triển khai trên Cloudflare Workers (miễn phí).

## 📋 Endpoints

- `GET /api/stocks` — Danh sách VN30
- `GET /api/stock-detail?symbol=XXX` — Chi tiết mã
- `GET /api/stock-history?symbol=XXX&days=60` — Lịch sử giá
- `GET /api/news?symbol=XXX` — Tin tức liên quan (RSS Google News, fallback mock)

### 1. Get All VN30 Stocks
```
GET /api/stocks
```

**Response:**
```json
[
  {
    "symbol": "VIC",
    "name": "Vingroup",
    "price": 85000,
    "change": 1500,
    "changePercent": 1.79,
    "volume": 2500000,
    "lastUpdate": "2025-10-27T01:00:00Z"
  }
]
```

### 2. Get Stock Detail
```
GET /api/stock-detail?symbol=VIC
```

**Response:**
```json
{
  "symbol": "VIC",
  "name": "Vingroup",
  "price": 85000,
  "change": 1500,
  "changePercent": 1.79,
  "volume": 2500000,
  "high": 86000,
  "low": 84000,
  "open": 84500,
  "lastUpdate": "2025-10-27T01:00:00Z"
}
```

### 3. Get Stock Price History
```
GET /api/stock-history?symbol=VIC&days=60
```

**Parameters:**
- `symbol` (required): Stock symbol (e.g., VIC, VHM, FPT)
- `days` (optional): Number of days to fetch (default: 60)

**Response:**
```json
[
  {
    "date": "2025-10-26T00:00:00Z",
    "open": 84500,
    "high": 86000,
    "low": 84000,
    "close": 85000,
    "volume": 2500000
  }
]
```

## 🚀 Deployment

### Prerequisites
1. Tạo tài khoản Cloudflare (miễn phí): https://dash.cloudflare.com/sign-up
2. Cài đặt Wrangler CLI:
```bash
npm install -g wrangler
```

### Deploy Steps

1. **Login to Cloudflare**
```bash
wrangler login
```

2. **Update wrangler.toml**
Mở file `wrangler.toml` và cập nhật `account_id` của bạn:
```toml
name = "stock-prophet-vn-api"
account_id = "YOUR_ACCOUNT_ID"  # Get from Cloudflare dashboard
workers_dev = true
```

3. **Deploy Worker**
```bash
cd cloudflare-worker
wrangler publish
```

4. **Get Worker URL**
Sau khi deploy thành công, bạn sẽ nhận được URL:
```
https://stock-prophet-vn-api.YOUR_SUBDOMAIN.workers.dev
```

5. **Update Flutter App**
Chạy app với API thật bằng `--dart-define`:
```bash
flutter run -d chrome \
  --dart-define=USE_REAL_API=true \
  --dart-define=API_BASE_URL=https://stock-prophet-vn-api.YOUR_SUBDOMAIN.workers.dev
```

## 📊 Data Sources

Worker này tự động fallback qua nhiều nguồn dữ liệu:

1. **Primary:** SSI iBoard API
   - URL: `https://iboard.ssi.com.vn/dchart/api/1.1/defaultAllStocks`
   - Ưu điểm: Dữ liệu real-time, public API

2. **Secondary:** Fireant API
   - URL: `https://restv2.fireant.vn/symbols/{symbol}/historical-quotes`
   - Ưu điểm: Historical data tốt

3. **Fallback:** Mock Data
   - Khi các API trên fail, tự động generate mock data
   - Đảm bảo app luôn hoạt động

## 🔒 CORS Configuration

Worker đã được cấu hình CORS để cho phép requests từ:
- Tất cả origins (`*`)
- Methods: GET, POST, PUT, DELETE, OPTIONS
- Headers: Content-Type

## 💰 Pricing

Cloudflare Workers Free Tier:
- ✅ 100,000 requests/day (FREE)
- ✅ 10ms CPU time per request
- ✅ No credit card required
- ✅ Perfect for development & small apps

## 🧪 Testing

Test API locally:
```bash
wrangler dev
```

Test với curl:
```bash
# Get all stocks
curl https://YOUR_WORKER_URL/api/stocks

# Get stock detail
curl "https://YOUR_WORKER_URL/api/stock-detail?symbol=VIC"

# Get price history
curl "https://YOUR_WORKER_URL/api/stock-history?symbol=VIC&days=30"
```

## 📝 Notes

- Worker tự động cache responses để giảm latency
- Rate limiting được apply bởi Cloudflare
- Data được normalize sang format chuẩn
- Tất cả prices đều ở đơn vị VND

## 🔧 Troubleshooting

### Error: "Account ID not found"
```bash
wrangler whoami  # Check logged in account
wrangler login   # Re-login if needed
```

### Error: "Worker exceeded CPU time limit"
- Giảm số lượng API calls
- Tối ưu hóa code trong `index.js`
- Sử dụng cache hiệu quả hơn

### API returns empty data
- Kiểm tra external APIs có hoạt động không
- Xem logs: `wrangler tail`
- Fallback sẽ trả về mock data

## 📚 Resources

- [Cloudflare Workers Docs](https://developers.cloudflare.com/workers/)
- [Wrangler CLI Docs](https://developers.cloudflare.com/workers/wrangler/)
- [Vietnamese Stock APIs](https://github.com/topics/vietnamese-stock-market)
