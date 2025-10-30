# Backend API Setup Guide

## Overview

The Stock Prophet VN app uses a Cloudflare Worker to fetch and cache Vietnamese stock data. This worker acts as a proxy/gateway to various Vietnamese stock data sources.

## Files

- **cloudflare_worker.js** - Main Cloudflare Worker script

## Setup Instructions

### Step 1: Create Cloudflare Account

1. Go to https://dash.cloudflare.com/
2. Sign up or log in
3. Add your domain or use a free subdomain

### Step 2: Create Cloudflare Worker

1. In Cloudflare Dashboard → Go to Workers & Pages
2. Click "Create application"
3. Select "Create Worker"
4. Name it something like `stock-prophet-api`

### Step 3: Deploy Worker Code

1. Open the worker editor
2. Copy the entire content of `cloudflare_worker.js`
3. Paste into the editor
4. Click "Save and Deploy"

### Step 4: Set Up KV Cache (Optional but Recommended)

1. In Cloudflare Dashboard → Workers → KV
2. Create a new namespace: `cache`
3. Go back to your worker → Settings
4. Add KV binding:
   - Variable name: `CACHE`
   - KV namespace: `cache`
5. Save and redeploy

### Step 5: Get Worker URL

1. After deployment, go to your worker page
2. Copy the Worker URL (e.g., `https://stock-prophet-api.your-domain.workers.dev`)
3. This is your `API_BASE_URL`

### Step 6: Update App Configuration

Run the app with the worker URL:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key \
  --dart-define=USE_REAL_API=true \
  --dart-define=API_BASE_URL=https://your-worker-url.workers.dev
```

## API Endpoints

### Get Stock List
```
GET /api/stocks

Response:
[
  {
    "symbol": "VIC",
    "name": "Vingroup",
    "price": 60000,
    "change": 500,
    "changePercent": 0.83,
    "volume": 5000000,
    "lastUpdate": "2024-01-15T10:30:00Z"
  },
  ...
]
```

### Get Historical Prices
```
GET /api/stock-history?symbol=VIC&days=60

Response:
[
  {
    "date": "2024-01-15",
    "open": 59500,
    "high": 60500,
    "low": 59000,
    "close": 60000,
    "volume": 5000000
  },
  ...
]
```

### Get Stock Fundamentals
```
GET /api/fundamentals?symbol=VIC

Response:
{
  "symbol": "VIC",
  "pe": 12.5,
  "eps": 4000,
  "roe": 15.2,
  "roa": 8.5,
  "debtRatio": 25.3,
  "dividend": 2.5,
  "marketCap": 600000000000,
  "lastUpdate": "2024-01-15T10:30:00Z"
}
```

### Get News
```
GET /api/news?symbol=VIC

Response:
[
  {
    "id": "news_VIC_0",
    "title": "VIC: Công ty công bố kết quả kinh doanh quý 3",
    "source": "VnExpress",
    "link": "https://example.com/news/0",
    "pubDate": "2024-01-15T10:30:00Z",
    "content": "Tin tức liên quan đến cổ phiếu VIC..."
  },
  ...
]
```

### Health Check
```
GET /health

Response:
{
  "status": "ok"
}
```

## Caching Strategy

The worker implements HTTP caching:

- **Stock prices** (5 minutes): Fetched frequently, short cache
- **Historical data** (1 hour): Stable historical data, longer cache
- **Fundamentals** (1 day): Changes less frequently
- **News** (30 minutes): Medium refresh rate

Cache hits return with header: `X-Cache: HIT`
Cache misses return with header: `X-Cache: MISS`

## Integrating Real Data Sources

### Currently Using
- Mock data generation (suitable for development/testing)

### Recommended Real Sources

#### 1. SSI API
- URL: `https://api.ssi.com.vn/`
- Pros: Comprehensive data, good uptime
- Cons: May require authentication
- Data: Stock prices, history, fundamentals

#### 2. VnExpress API
- URL: `https://api.vnexpress.net/`
- Data: News, market data
- Rate limit: Check their API docs

#### 3. CafeF
- Website: `https://cafef.vn/`
- Method: Web scraping (BeautifulSoup or similar)
- Data: News, analysis, market commentary

#### 4. Fireant
- URL: `https://fireant.vn/api/`
- Data: Stock screening, analysis

### Integration Example

```javascript
// Replace mock fetch with real API call
async function fetchVN30StockData() {
  try {
    // Example: Fetch from SSI API
    const response = await fetch('https://api.ssi.com.vn/stocks/realtime', {
      method: 'GET',
      headers: {
        'Authorization': 'Bearer YOUR_API_KEY',
        'Content-Type': 'application/json'
      }
    });

    const data = await response.json();

    // Transform to app format
    return data.stocks.map(stock => ({
      symbol: stock.code,
      name: stock.name,
      price: stock.price,
      change: stock.change,
      changePercent: stock.changePercent,
      volume: stock.volume,
      lastUpdate: new Date().toISOString()
    }));
  } catch (error) {
    console.error('SSI API error:', error);
    // Fallback to mock data
    return generateMockData();
  }
}
```

## Development vs Production

### Development
- Use mock data (no API keys needed)
- Test locally with `wrangler dev`
- No rate limiting concerns

### Production
- Integrate real data sources
- Add API key management
- Implement rate limiting
- Monitor error rates
- Set up alerting

## Performance Considerations

1. **Response time**: Target < 200ms with cache hit
2. **Cache hit rate**: Aim for > 80%
3. **Rate limits**: Respect source API limits
4. **Error handling**: Graceful degradation to mock data
5. **CORS**: Enabled for all origins (configure as needed)

## Troubleshooting

### Worker not responding
- Check worker status in Cloudflare Dashboard
- Verify worker URL is correct
- Check CORS headers are set

### Cache not working
- Verify KV namespace is bound
- Check cache key format
- Monitor KV usage in dashboard

### Slow responses
- Check upstream API response times
- Review cache hit/miss ratio
- Optimize data transformation logic

### Authentication errors
- Verify API keys are correct
- Check IP whitelisting if required
- Ensure OAuth tokens are refreshed

## Deployment

### Deploy to Production

```bash
# Using Wrangler CLI
npm install -g wrangler

# Login to Cloudflare
wrangler login

# Deploy
wrangler deploy cloudflare_worker.js

# Or use Cloudflare Dashboard UI
# Copy and paste code directly
```

### Monitoring

1. Cloudflare Dashboard → Workers Analytics
2. View requests, errors, and performance metrics
3. Set up alerts for error rates

## Next Steps

1. Deploy worker to production
2. Integrate with real Vietnamese stock APIs
3. Test all endpoints with actual data
4. Monitor performance and error rates
5. Set up automated backup/fallback data

## Testing the API

### Local Testing

```bash
# Test stock list
curl https://your-worker-url.workers.dev/api/stocks

# Test history
curl "https://your-worker-url.workers.dev/api/stock-history?symbol=VIC&days=60"

# Test fundamentals
curl "https://your-worker-url.workers.dev/api/fundamentals?symbol=VIC"

# Test news
curl "https://your-worker-url.workers.dev/api/news?symbol=VIC"
```

### In App

Run with:
```bash
flutter run \
  --dart-define=USE_REAL_API=true \
  --dart-define=API_BASE_URL=https://your-worker-url
```

Then:
1. Navigate to stock list
2. Should fetch real data from worker
3. Check app logs for any errors

## Security

- No sensitive data should be hardcoded
- Use environment variables for API keys
- Implement rate limiting
- Validate input parameters
- Add request signing if needed
- Use HTTPS only (Cloudflare enforces this)

## Cost

Cloudflare Workers:
- Free tier: 100,000 requests/day
- Paid: $5 + additional requests
- KV storage: $0.50 per million read operations

Suitable for production use if monitoring is implemented.

---

## Support

For issues with the worker:
1. Check Cloudflare Worker logs
2. Test with curl/Postman
3. Verify upstream API status
4. Review rate limiting
5. Check for CORS issues
