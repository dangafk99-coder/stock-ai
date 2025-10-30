/**
 * Stock Prophet VN - Cloudflare Worker
 *
 * This worker fetches Vietnamese stock data from various sources and serves it to the app.
 *
 * Setup instructions:
 * 1. Create a Cloudflare account and add your domain
 * 2. Go to Workers & Pages > Create application
 * 3. Copy this code into the worker editor
 * 4. Deploy
 * 5. Update your API_BASE_URL in the app
 */

// Configuration
const CONFIG = {
  // Cache TTL in seconds
  CACHE_TTL: 300, // 5 minutes for stock prices
  HISTORY_TTL: 3600, // 1 hour for historical data
  FUNDAMENTALS_TTL: 86400, // 1 day for fundamentals
  NEWS_TTL: 1800, // 30 minutes for news

  // VN30 stocks list
  VN30_SYMBOLS: [
    'VIC', 'VHM', 'VRE', 'VNM', 'SAB', 'GAS', 'CTG', 'BID', 'TCB', 'VCB',
    'MWG', 'FPT', 'MSN', 'PLX', 'POW', 'HPG', 'VPB', 'TPB', 'MBB', 'HDB',
    'ACB', 'STB', 'EIB', 'LPB', 'PDR', 'GEX', 'KDH', 'DPM', 'VJC', 'SSI'
  ],
};

// CORS headers
const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
  'Content-Type': 'application/json',
};

// Main request handler
export default {
  async fetch(request, env, ctx) {
    // Handle CORS preflight
    if (request.method === 'OPTIONS') {
      return new Response(null, { headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    const pathname = url.pathname;

    // Route requests
    if (pathname === '/api/stocks') {
      return handleGetStocks(request, env, ctx);
    } else if (pathname === '/api/stock-history') {
      return handleGetStockHistory(request, env, ctx);
    } else if (pathname === '/api/fundamentals') {
      return handleGetFundamentals(request, env, ctx);
    } else if (pathname === '/api/news') {
      return handleGetNews(request, env, ctx);
    } else if (pathname === '/health') {
      return new Response(JSON.stringify({ status: 'ok' }), {
        headers: CORS_HEADERS,
      });
    } else {
      return new Response(JSON.stringify({ error: 'Not found' }), {
        status: 404,
        headers: CORS_HEADERS,
      });
    }
  },
};

// Get current stock prices for VN30
async function handleGetStocks(request, env, ctx) {
  try {
    const cacheKey = 'stocks:vn30';

    // Try to get from cache
    const cached = await getFromCache(env, cacheKey);
    if (cached) {
      return new Response(JSON.stringify(cached), {
        headers: { ...CORS_HEADERS, 'X-Cache': 'HIT' },
      });
    }

    // Fetch from data sources
    const stocks = await fetchVN30StockData();

    // Cache the result
    await saveToCache(env, cacheKey, stocks, CONFIG.CACHE_TTL);

    return new Response(JSON.stringify(stocks), {
      headers: { ...CORS_HEADERS, 'X-Cache': 'MISS' },
    });
  } catch (error) {
    console.error('Error fetching stocks:', error);
    return new Response(
      JSON.stringify({
        error: 'Failed to fetch stock data',
        details: error.message
      }),
      { status: 500, headers: CORS_HEADERS }
    );
  }
}

// Get historical price data
async function handleGetStockHistory(request, env, ctx) {
  try {
    const url = new URL(request.url);
    const symbol = url.searchParams.get('symbol') || 'VIC';
    const days = parseInt(url.searchParams.get('days')) || 60;

    if (!CONFIG.VN30_SYMBOLS.includes(symbol)) {
      return new Response(
        JSON.stringify({ error: 'Invalid stock symbol' }),
        { status: 400, headers: CORS_HEADERS }
      );
    }

    const cacheKey = `history:${symbol}:${days}`;

    // Try cache
    const cached = await getFromCache(env, cacheKey);
    if (cached) {
      return new Response(JSON.stringify(cached), {
        headers: { ...CORS_HEADERS, 'X-Cache': 'HIT' },
      });
    }

    // Generate mock historical data (replace with real API call)
    const history = generateMockHistory(symbol, days);

    // Cache result
    await saveToCache(env, cacheKey, history, CONFIG.HISTORY_TTL);

    return new Response(JSON.stringify(history), {
      headers: { ...CORS_HEADERS, 'X-Cache': 'MISS' },
    });
  } catch (error) {
    console.error('Error fetching history:', error);
    return new Response(
      JSON.stringify({ error: 'Failed to fetch history' }),
      { status: 500, headers: CORS_HEADERS }
    );
  }
}

// Get fundamentals data
async function handleGetFundamentals(request, env, ctx) {
  try {
    const url = new URL(request.url);
    const symbol = url.searchParams.get('symbol') || 'VIC';

    if (!CONFIG.VN30_SYMBOLS.includes(symbol)) {
      return new Response(
        JSON.stringify({ error: 'Invalid stock symbol' }),
        { status: 400, headers: CORS_HEADERS }
      );
    }

    const cacheKey = `fundamentals:${symbol}`;

    // Try cache
    const cached = await getFromCache(env, cacheKey);
    if (cached) {
      return new Response(JSON.stringify(cached), {
        headers: { ...CORS_HEADERS, 'X-Cache': 'HIT' },
      });
    }

    // Generate mock fundamentals (replace with real API call to SSI or similar)
    const fundamentals = generateMockFundamentals(symbol);

    // Cache result
    await saveToCache(env, cacheKey, fundamentals, CONFIG.FUNDAMENTALS_TTL);

    return new Response(JSON.stringify(fundamentals), {
      headers: { ...CORS_HEADERS, 'X-Cache': 'MISS' },
    });
  } catch (error) {
    console.error('Error fetching fundamentals:', error);
    return new Response(
      JSON.stringify({ error: 'Failed to fetch fundamentals' }),
      { status: 500, headers: CORS_HEADERS }
    );
  }
}

// Get news
async function handleGetNews(request, env, ctx) {
  try {
    const url = new URL(request.url);
    const symbol = url.searchParams.get('symbol');

    const cacheKey = symbol ? `news:${symbol}` : 'news:general';

    // Try cache
    const cached = await getFromCache(env, cacheKey);
    if (cached) {
      return new Response(JSON.stringify(cached), {
        headers: { ...CORS_HEADERS, 'X-Cache': 'HIT' },
      });
    }

    // Generate mock news (replace with real news scraping)
    const news = generateMockNews(symbol);

    // Cache result
    await saveToCache(env, cacheKey, news, CONFIG.NEWS_TTL);

    return new Response(JSON.stringify(news), {
      headers: { ...CORS_HEADERS, 'X-Cache': 'MISS' },
    });
  } catch (error) {
    console.error('Error fetching news:', error);
    return new Response(
      JSON.stringify({ error: 'Failed to fetch news' }),
      { status: 500, headers: CORS_HEADERS }
    );
  }
}

// Fetch VN30 stock data from external source
async function fetchVN30StockData() {
  // TODO: Replace with real API calls to:
  // - SSI API
  // - VnExpress API
  // - CafeF API
  // - Fireant API

  // For now, generate mock data
  return CONFIG.VN30_SYMBOLS.map(symbol => ({
    symbol,
    name: getStockName(symbol),
    price: generateRandomPrice(symbol),
    change: generateRandomChange(),
    changePercent: generateRandomChangePercent(),
    volume: generateRandomVolume(),
    lastUpdate: new Date().toISOString(),
  }));
}

// Generate mock historical data
function generateMockHistory(symbol, days) {
  const history = [];
  const now = new Date();
  let price = generateRandomPrice(symbol);

  for (let i = days; i >= 0; i--) {
    const date = new Date(now);
    date.setDate(date.getDate() - i);

    const change = (Math.random() - 0.5) * price * 0.05; // ±2.5%
    price += change;

    const open = price * (0.98 + Math.random() * 0.04);
    const close = price;
    const high = Math.max(open, close) * (1 + Math.random() * 0.03);
    const low = Math.min(open, close) * (1 - Math.random() * 0.03);
    const volume = Math.random() * 5000000 + 500000;

    history.push({
      date: date.toISOString().split('T')[0],
      open: Math.round(open * 100) / 100,
      high: Math.round(high * 100) / 100,
      low: Math.round(low * 100) / 100,
      close: Math.round(close * 100) / 100,
      volume: Math.round(volume),
    });
  }

  return history;
}

// Generate mock fundamentals
function generateMockFundamentals(symbol) {
  return {
    symbol,
    pe: (Math.random() * 20 + 5).toFixed(2),
    eps: (Math.random() * 10000 + 1000).toFixed(0),
    roe: (Math.random() * 20 + 5).toFixed(2),
    roa: (Math.random() * 10 + 2).toFixed(2),
    debtRatio: (Math.random() * 50 + 10).toFixed(2),
    dividend: (Math.random() * 5).toFixed(2),
    marketCap: Math.round(Math.random() * 100000000000),
    lastUpdate: new Date().toISOString(),
  };
}

// Generate mock news
function generateMockNews(symbol) {
  const titles = [
    `${symbol}: Công ty công bố kết quả kinh doanh quý 3`,
    `${symbol}: Cổ phiếu tăng mạnh sau tin tốt từ thị trường`,
    `${symbol}: Nhà đầu tư tăng cơ cấu tài chính`,
    `${symbol}: Doanh số bán hàng vượt kỳ vọng`,
    `${symbol}: Công ty hoạt động tốt trong năm 2024`,
  ];

  return Array.from({ length: 5 }, (_, i) => ({
    id: `news_${symbol}_${i}`,
    title: titles[i % titles.length],
    source: ['VnExpress', 'CafeF', 'SSI', 'Fireant'][i % 4],
    link: `https://example.com/news/${i}`,
    pubDate: new Date(Date.now() - i * 3600000).toISOString(),
    content: `Tin tức liên quan đến cổ phiếu ${symbol}...`,
  }));
}

// Helper functions
function getStockName(symbol) {
  const names = {
    'VIC': 'Vingroup',
    'VHM': 'Vinhomes',
    'VRE': 'Vincom Retail',
    'VNM': 'Vietnam Dairy',
    'SAB': 'Sabeco',
    'GAS': 'PetroVietnam Gas',
    'CTG': 'VietinBank',
    'BID': 'BIDV',
    'TCB': 'Techcombank',
    'VCB': 'Vietcombank',
    'MWG': 'Mobile World',
    'FPT': 'FPT Corporation',
    'MSN': 'Masan Group',
    'PLX': 'Petrolimex',
    'POW': 'PetroVietnam Power',
    'HPG': 'Hoa Phat Group',
    'VPB': 'VPBank',
    'TPB': 'TPBank',
    'MBB': 'Military Bank',
    'HDB': 'HD Bank',
    'ACB': 'Asia Commercial Bank',
    'STB': 'Saigon-Hanoi Bank',
    'EIB': 'Eximbank',
    'LPB': 'LienVietPostBank',
    'PDR': 'Phat Dat Real Estate',
    'GEX': 'Gelex Group',
    'KDH': 'Khang Dien House',
    'DPM': 'PetroVietnam Fertilizer',
    'VJC': 'VietJet Air',
    'SSI': 'SSI Securities',
  };
  return names[symbol] || symbol;
}

function generateRandomPrice(symbol) {
  // Different price ranges for different stocks
  const basePrices = {
    'VIC': 60000,
    'VNM': 90000,
    'VCB': 240000,
    'TCB': 210000,
  };
  const basePrice = basePrices[symbol] || (20000 + Math.random() * 80000);
  return basePrice * (0.95 + Math.random() * 0.1);
}

function generateRandomChange() {
  return Math.round((Math.random() - 0.5) * 10000 * 100) / 100;
}

function generateRandomChangePercent() {
  return Math.round((Math.random() - 0.5) * 5 * 100) / 100;
}

function generateRandomVolume() {
  return Math.round(Math.random() * 10000000 + 100000);
}

// Cache management
async function getFromCache(env, key) {
  if (!env.CACHE) return null;

  try {
    const data = await env.CACHE.get(key);
    return data ? JSON.parse(data) : null;
  } catch (e) {
    return null;
  }
}

async function saveToCache(env, key, value, ttl) {
  if (!env.CACHE) return;

  try {
    const expirationTtl = Math.min(ttl, 60 * 60); // Max 1 hour for KV
    await env.CACHE.put(
      key,
      JSON.stringify(value),
      { expirationTtl }
    );
  } catch (e) {
    console.error('Cache error:', e);
  }
}

/*
 * Deployment Instructions:
 *
 * 1. Create Cloudflare account and add domain
 * 2. Go to Workers & Pages > Create application
 * 3. Copy this entire script
 * 4. Paste into worker editor
 * 5. Deploy
 * 6. Note the worker URL (e.g., https://my-worker.your-domain.workers.dev)
 * 7. In your Flutter app, set:
 *    --dart-define=API_BASE_URL=https://your-worker.your-domain.workers.dev
 *    --dart-define=USE_REAL_API=true
 *
 * 8. To use with KV caching:
 *    - Create KV namespace in Cloudflare dashboard
 *    - Bind it to this worker as "CACHE"
 *    - Redeploy
 *
 * 9. Real Data Sources to integrate:
 *    - SSI API: https://api.ssi.com.vn/
 *    - VnExpress: https://api.vnexpress.net/
 *    - CafeF: https://cafef.vn/
 *    - Fireant: https://fireant.vn/api/
 *
 * 10. Rate limiting: Implement based on source limits
 *     (Usually 1-5 requests per second)
 */
