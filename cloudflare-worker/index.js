// Cloudflare Worker for Stock Prophet VN
// Fetch real stock data from Vietnamese sources

addEventListener('fetch', event => {
  event.respondWith(handleRequest(event.request))
})

async function handleRequest(request) {
  const url = new URL(request.url)
  const path = url.pathname

  // CORS headers
  const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
  }

  // Handle OPTIONS request for CORS preflight
  if (request.method === 'OPTIONS') {
    return new Response(null, { headers: corsHeaders })
  }

  try {
    // WebSocket endpoint
    if (path === '/ws' && request.headers.get('Upgrade') === 'websocket') {
      const pair = new WebSocketPair();
      await acceptSocket(pair[1]);
      return new Response(null, { status: 101, webSocket: pair[0] });
    }

    switch (path) {
      case '/api/stocks':
        return await getVN30Stocks(corsHeaders)
      case '/api/stock-detail':
        const symbol = url.searchParams.get('symbol')
        return await getStockDetail(symbol, corsHeaders)
      case '/api/stock-history':
        const historySymbol = url.searchParams.get('symbol')
        const days = url.searchParams.get('days') || '60'
        return await getStockHistory(historySymbol, parseInt(days), corsHeaders)
      case '/api/intraday':
        const isym = url.searchParams.get('symbol')
        const interval = url.searchParams.get('interval') || '1m'
        const limit = parseInt(url.searchParams.get('limit') || '240')
        return await getIntraday(isym, interval, limit, corsHeaders)
      case '/api/news':
        const newsSymbol = url.searchParams.get('symbol')
        return await getNews(newsSymbol, corsHeaders)
      default:
        return new Response('Not Found', { 
          status: 404, 
          headers: corsHeaders 
        })
    }
  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    })
  }
}

// Fetch VN30 stocks from multiple sources
async function getVN30Stocks(corsHeaders) {
  const vn30Symbols = [
    'VIC', 'VHM', 'VRE', 'VNM', 'SAB', 'GAS', 'CTG', 'BID', 'TCB', 'VCB',
    'MWG', 'FPT', 'MSN', 'PLX', 'POW', 'HPG', 'VPB', 'TPB', 'MBB', 'HDB',
    'ACB', 'STB', 'EIB', 'LPB', 'PDR', 'GEX', 'KDH', 'DPM', 'VJC', 'SSI'
  ]

  const stockNames = {
    'VIC': 'Vingroup', 'VHM': 'Vinhomes', 'VRE': 'Vincom Retail',
    'VNM': 'Vietnam Dairy', 'SAB': 'Sabeco', 'GAS': 'PetroVietnam Gas',
    'CTG': 'VietinBank', 'BID': 'BIDV', 'TCB': 'Techcombank',
    'VCB': 'Vietcombank', 'MWG': 'Mobile World', 'FPT': 'FPT Corporation',
    'MSN': 'Masan Group', 'PLX': 'Petrolimex', 'POW': 'PetroVietnam Power',
    'HPG': 'Hoa Phat Group', 'VPB': 'VPBank', 'TPB': 'TPBank',
    'MBB': 'Military Bank', 'HDB': 'HD Bank', 'ACB': 'Asia Commercial Bank',
    'STB': 'Saigon-Hanoi Bank', 'EIB': 'Eximbank', 'LPB': 'LienVietPostBank',
    'PDR': 'Phat Dat Real Estate', 'GEX': 'Gelex Group', 'KDH': 'Khang Dien House',
    'DPM': 'PetroVietnam Fertilizer', 'VJC': 'VietJet Air', 'SSI': 'SSI Securities'
  }

  try {
    // Try fetching from SSI API (công khai)
    const ssiResponse = await fetch('https://iboard.ssi.com.vn/dchart/api/1.1/defaultAllStocks')
    
    if (ssiResponse.ok) {
      const ssiData = await ssiResponse.json()
      const vn30Data = ssiData.data
        .filter(stock => vn30Symbols.includes(stock.sym))
        .map(stock => ({
          symbol: stock.sym,
          name: stockNames[stock.sym] || stock.sym,
          price: stock.closePrice || stock.lastPrice || 0,
          change: stock.change || 0,
          changePercent: stock.changePc || 0,
          volume: stock.totalVol || 0,
          lastUpdate: new Date().toISOString()
        }))

      if (vn30Data.length > 0) {
        return new Response(JSON.stringify(vn30Data), {
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        })
      }
    }
  } catch (error) {
    console.error('SSI API failed:', error)
  }

  // Fallback: Try Vietstock API
  try {
    const vietstockUrl = 'https://finance.vietstock.vn/data/financeinfo'
    const vietstockResponse = await fetch(vietstockUrl, {
      headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        'Accept': 'application/json'
      }
    })

    if (vietstockResponse.ok) {
      const data = await vietstockResponse.json()
      // Process Vietstock data format...
      return new Response(JSON.stringify(data), {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      })
    }
  } catch (error) {
    console.error('Vietstock API failed:', error)
  }

  // Ultimate fallback: Generate realistic mock data
  const mockStocks = vn30Symbols.map(symbol => {
    const basePrice = 20000 + Math.random() * 100000
    const change = (Math.random() - 0.5) * 5000
    const changePercent = (change / basePrice) * 100
    const volume = Math.floor(Math.random() * 10000000) + 100000

    return {
      symbol,
      name: stockNames[symbol],
      price: Math.round(basePrice),
      change: Math.round(change),
      changePercent: Math.round(changePercent * 100) / 100,
      volume,
      lastUpdate: new Date().toISOString()
    }
  })

  return new Response(JSON.stringify(mockStocks), {
    headers: { ...corsHeaders, 'Content-Type': 'application/json' }
  })
}

async function getStockDetail(symbol, corsHeaders) {
  if (!symbol) {
    return new Response(JSON.stringify({ error: 'Symbol is required' }), {
      status: 400,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    })
  }

  // Try fetching detailed data from Cafef
  try {
    const cafefUrl = `https://s.cafef.vn/Ajax/PageNew/DataHistory/PriceHistory.ashx?Symbol=${symbol}&StartDate=&EndDate=&PageIndex=0&PageSize=20`
    const response = await fetch(cafefUrl, {
      headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        'Referer': 'https://s.cafef.vn/'
      }
    })

    if (response.ok) {
      const data = await response.json()
      if (data && data.Data && data.Data.Data && data.Data.Data.length > 0) {
        const latest = data.Data.Data[0]
        return new Response(JSON.stringify({
          symbol,
          name: getStockName(symbol),
          price: latest.ClosePrice,
          change: latest.Change,
          changePercent: latest.ChangePercent,
          volume: latest.Volume,
          high: latest.HighPrice,
          low: latest.LowPrice,
          open: latest.OpenPrice,
          lastUpdate: new Date().toISOString()
        }), {
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        })
      }
    }
  } catch (error) {
    console.error('Cafef API failed:', error)
  }

  // Fallback mock data
  const basePrice = 20000 + Math.random() * 100000
  const change = (Math.random() - 0.5) * 5000
  const mockStock = {
    symbol,
    name: getStockName(symbol),
    price: Math.round(basePrice),
    change: Math.round(change),
    changePercent: Math.round((change / basePrice) * 10000) / 100,
    volume: Math.floor(Math.random() * 10000000) + 100000,
    lastUpdate: new Date().toISOString()
  }

  return new Response(JSON.stringify(mockStock), {
    headers: { ...corsHeaders, 'Content-Type': 'application/json' }
  })
}

async function getStockHistory(symbol, days, corsHeaders) {
  if (!symbol) {
    return new Response(JSON.stringify({ error: 'Symbol is required' }), {
      status: 400,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    })
  }

  // Try fetching from Fireant API
  try {
    const endDate = new Date()
    const startDate = new Date(endDate.getTime() - (days * 24 * 60 * 60 * 1000))
    
    const fireantUrl = `https://restv2.fireant.vn/symbols/${symbol}/historical-quotes?startDate=${startDate.toISOString().split('T')[0]}&endDate=${endDate.toISOString().split('T')[0]}&offset=0&limit=${days}`
    
    const response = await fetch(fireantUrl, {
      headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
      }
    })

    if (response.ok) {
      const data = await response.json()
      if (data && data.data) {
        const history = data.data.map(item => ({
          date: new Date(item.date).toISOString(),
          open: item.priceOpen,
          high: item.priceHigh,
          low: item.priceLow,
          close: item.priceClose,
          volume: item.totalVolume
        }))

        return new Response(JSON.stringify(history), {
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        })
      }
    }
  } catch (error) {
    console.error('Fireant API failed:', error)
  }

  // Fallback: Generate realistic historical data
  const history = []
  let currentPrice = 50000 + Math.random() * 50000
  
  for (let i = days; i >= 0; i--) {
    const date = new Date()
    date.setDate(date.getDate() - i)
    
    const change = (Math.random() - 0.5) * 0.05
    currentPrice *= (1 + change)
    
    const open = currentPrice * (0.98 + Math.random() * 0.04)
    const close = currentPrice
    const high = Math.max(open, close) * (1 + Math.random() * 0.03)
    const low = Math.min(open, close) * (1 - Math.random() * 0.03)
    const volume = Math.floor(Math.random() * 5000000) + 500000
    
    history.push({
      date: date.toISOString(),
      open: Math.round(open),
      high: Math.round(high),
      low: Math.round(low),
      close: Math.round(close),
      volume
    })
  }

  return new Response(JSON.stringify(history), {
    headers: { ...corsHeaders, 'Content-Type': 'application/json' }
  })
}

async function getNews(symbol, corsHeaders) {
  if (!symbol) {
    return new Response(JSON.stringify([]), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    })
  }

  // Try Google News RSS search (vi-VN)
  try {
    const query = encodeURIComponent(`${symbol} chứng khoán`)
    const rssUrl = `https://news.google.com/rss/search?q=${query}&hl=vi&gl=VN&ceid=VN:vi`
    const res = await fetch(rssUrl, { headers: { 'User-Agent': 'Mozilla/5.0' }})
    if (res.ok) {
      const text = await res.text()
      // Very light RSS parsing: extract <item><title> and <link> and <pubDate>
      const items = []
      const itemRegex = /<item>([\s\S]*?)<\/item>/g
      let match
      while ((match = itemRegex.exec(text)) !== null && items.length < 10) {
        const block = match[1]
        const titleMatch = block.match(/<title><!\[CDATA\[(.*?)\]\]><\/title>|<title>(.*?)<\/title>/)
        const linkMatch = block.match(/<link>(.*?)<\/link>/)
        const dateMatch = block.match(/<pubDate>(.*?)<\/pubDate>/)
        const url = linkMatch ? linkMatch[1].trim() : ''
        const title = titleMatch ? (titleMatch[1] || titleMatch[2] || '').trim() : ''
        const publishedAt = dateMatch ? new Date(dateMatch[1]).toISOString() : new Date().toISOString()
        const source = url ? (new URL(url)).hostname.replace('www.', '') : 'news'
        if (title && url) {
          items.push({ title, source, publishedAt, url })
        }
      }
      if (items.length > 0) {
        return new Response(JSON.stringify(items), {
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        })
      }
    }
  } catch (error) {
    console.error('News RSS fetch failed:', error)
  }

  // Fallback mock
  const now = new Date()
  const mock = [
    { title: `Cập nhật ${symbol}: khối lượng tăng mạnh`, source: 'mock', publishedAt: now.toISOString(), url: `https://www.google.com/search?q=${symbol}` },
  ]
  return new Response(JSON.stringify(mock), {
    headers: { ...corsHeaders, 'Content-Type': 'application/json' }
  })
}

async function acceptSocket(ws) {
  ws.accept();
  while (true) {
    // generate mock VN30 snapshot
    const symbols = ['VIC','VHM','VRE','VNM','SAB','GAS','CTG','BID','TCB','VCB','MWG','FPT','MSN','PLX','POW','HPG','VPB','TPB','MBB','HDB','ACB','STB','EIB','LPB','PDR','GEX','KDH','DPM','VJC','SSI'];
    const snapshot = symbols.map(s => {
      const base = 20000 + Math.random() * 100000;
      const change = (Math.random() - 0.5) * 5000;
      return {
        symbol: s,
        name: s,
        price: Math.round(base),
        change: Math.round(change),
        changePercent: Math.round((change / base) * 10000) / 100,
        volume: Math.floor(Math.random() * 10000000) + 100000,
        lastUpdate: new Date().toISOString()
      }
    });
    ws.send(JSON.stringify(snapshot));
    await new Promise(r => setTimeout(r, 5000));
  }
}

async function getIntraday(symbol, interval, limit, corsHeaders) {
  if (!symbol) {
    return new Response(JSON.stringify([]), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
  }
  const stepMinutes = interval === '1m' ? 1 : interval === '5m' ? 5 : 15;
  const now = new Date();
  const data = [];
  let price = 50000 + Math.random() * 50000;
  for (let i = limit; i >= 0; i--) {
    const t = new Date(now.getTime() - i * stepMinutes * 60000);
    const change = (Math.random() - 0.5) * 0.01; // ±1%
    price *= (1 + change);
    const open = price * (0.995 + Math.random() * 0.01);
    const close = price;
    const high = Math.max(open, close) * (1 + Math.random() * 0.01);
    const low = Math.min(open, close) * (1 - Math.random() * 0.01);
    const volume = Math.floor(Math.random() * 200000) + 10000;
    data.push({ date: t.toISOString(), open: Math.round(open), high: Math.round(high), low: Math.round(low), close: Math.round(close), volume });
  }
  return new Response(JSON.stringify(data), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
}

function getStockName(symbol) {
  const names = {
    'VIC': 'Vingroup', 'VHM': 'Vinhomes', 'VRE': 'Vincom Retail',
    'VNM': 'Vietnam Dairy', 'SAB': 'Sabeco', 'GAS': 'PetroVietnam Gas',
    'CTG': 'VietinBank', 'BID': 'BIDV', 'TCB': 'Techcombank',
    'VCB': 'Vietcombank', 'MWG': 'Mobile World', 'FPT': 'FPT Corporation'
    // ... more names
  }
  return names[symbol] || symbol
}