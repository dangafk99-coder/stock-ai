import yfinance as yf
import pandas as pd
import numpy as np
from datetime import datetime, timedelta
import requests
import json
import os
from typing import List, Dict, Tuple
import logging

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

class VNStockDataCollector:
    """Collect Vietnamese stock data for AI training"""
    
    VN30_SYMBOLS = [
        'VIC', 'VHM', 'VRE', 'VNM', 'SAB', 'GAS', 'CTG', 'BID', 'TCB', 'VCB',
        'MWG', 'FPT', 'MSN', 'PLX', 'POW', 'HPG', 'VPB', 'TPB', 'MBB', 'HDB',
        'ACB', 'STB', 'EIB', 'LPB', 'PDR', 'GEX', 'KDH', 'DPM', 'VJC', 'SSI'
    ]
    
    def __init__(self, data_dir: str = "data"):
        """Initialize data collector
        
        Args:
            data_dir: Directory to store collected data
        """
        self.data_dir = data_dir
        os.makedirs(data_dir, exist_ok=True)
        
    def collect_from_fireant(self, symbol: str, days: int = 365) -> pd.DataFrame:
        """Collect data from Fireant API"""
        try:
            end_date = datetime.now()
            start_date = end_date - timedelta(days=days)
            
            url = f"https://restv2.fireant.vn/symbols/{symbol}/historical-quotes"
            params = {
                'startDate': start_date.strftime('%Y-%m-%d'),
                'endDate': end_date.strftime('%Y-%m-%d'),
                'offset': 0,
                'limit': days
            }
            
            headers = {
                'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
            }
            
            response = requests.get(url, params=params, headers=headers)
            
            if response.status_code == 200:
                data = response.json()
                if data and 'data' in data:
                    df = pd.DataFrame(data['data'])
                    df['date'] = pd.to_datetime(df['date'])
                    df = df.rename(columns={
                        'priceOpen': 'open',
                        'priceHigh': 'high',
                        'priceLow': 'low',
                        'priceClose': 'close',
                        'totalVolume': 'volume'
                    })
                    df = df[['date', 'open', 'high', 'low', 'close', 'volume']]
                    df = df.sort_values('date').reset_index(drop=True)
                    logger.info(f"Collected {len(df)} records for {symbol} from Fireant")
                    return df
        except Exception as e:
            logger.error(f"Error collecting {symbol} from Fireant: {e}")
        
        return pd.DataFrame()
    
    def collect_from_cafef(self, symbol: str, days: int = 365) -> pd.DataFrame:
        """Collect data from Cafef API"""
        try:
            url = f"https://s.cafef.vn/Ajax/PageNew/DataHistory/PriceHistory.ashx"
            params = {
                'Symbol': symbol,
                'StartDate': '',
                'EndDate': '',
                'PageIndex': 0,
                'PageSize': days
            }
            
            headers = {
                'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
                'Referer': 'https://s.cafef.vn/'
            }
            
            response = requests.get(url, params=params, headers=headers)
            
            if response.status_code == 200:
                data = response.json()
                if data and 'Data' in data and 'Data' in data['Data']:
                    records = data['Data']['Data']
                    df = pd.DataFrame(records)
                    
                    df = df.rename(columns={
                        'Ngay': 'date',
                        'OpenPrice': 'open',
                        'HighPrice': 'high',
                        'LowPrice': 'low',
                        'ClosePrice': 'close',
                        'Volume': 'volume'
                    })
                    
                    df['date'] = pd.to_datetime(df['date'])
                    df = df[['date', 'open', 'high', 'low', 'close', 'volume']]
                    df = df.sort_values('date').reset_index(drop=True)
                    logger.info(f"Collected {len(df)} records for {symbol} from Cafef")
                    return df
        except Exception as e:
            logger.error(f"Error collecting {symbol} from Cafef: {e}")
        
        return pd.DataFrame()
    
    def generate_mock_data(self, symbol: str, days: int = 365) -> pd.DataFrame:
        """Generate realistic mock data for testing"""
        logger.info(f"Generating mock data for {symbol}")
        
        dates = pd.date_range(
            start=datetime.now() - timedelta(days=days),
            end=datetime.now(),
            freq='D'
        )
        
        # Remove weekends
        dates = dates[dates.weekday < 5]
        
        # Starting price
        base_price = np.random.uniform(20000, 120000)
        prices = []
        volumes = []
        
        for i, date in enumerate(dates):
            # Simulate price movement with volatility
            if i == 0:
                price = base_price
            else:
                # Daily return with some trend and volatility
                daily_return = np.random.normal(0.001, 0.03)  # ~0.1% mean, 3% volatility
                price = prices[-1]['close'] * (1 + daily_return)
            
            # Generate OHLC with realistic relationships
            close = price
            open_price = close * np.random.uniform(0.99, 1.01)
            high = max(open_price, close) * np.random.uniform(1.0, 1.02)
            low = min(open_price, close) * np.random.uniform(0.98, 1.0)
            volume = np.random.randint(100000, 5000000)
            
            prices.append({
                'date': date,
                'open': round(open_price),
                'high': round(high),
                'low': round(low),
                'close': round(close),
                'volume': volume
            })
            
            volumes.append(volume)
        
        df = pd.DataFrame(prices)
        return df
    
    def collect_symbol_data(self, symbol: str, days: int = 500) -> pd.DataFrame:
        """Collect data for a single symbol from multiple sources"""
        logger.info(f"Collecting data for {symbol}")
        
        # Try Fireant first
        df = self.collect_from_fireant(symbol, days)
        
        # If Fireant fails, try Cafef
        if df.empty:
            df = self.collect_from_cafef(symbol, days)
        
        # If all APIs fail, generate mock data
        if df.empty:
            df = self.generate_mock_data(symbol, days)
        
        # Add symbol column
        df['symbol'] = symbol
        
        # Calculate technical indicators
        df = self.add_technical_indicators(df)
        
        # Save to CSV
        filepath = os.path.join(self.data_dir, f"{symbol}_data.csv")
        df.to_csv(filepath, index=False)
        logger.info(f"Saved {symbol} data to {filepath}")
        
        return df
    
    def add_technical_indicators(self, df: pd.DataFrame) -> pd.DataFrame:
        """Add technical indicators to the dataframe"""
        df = df.copy()
        
        # Moving averages
        df['sma_5'] = df['close'].rolling(window=5).mean()
        df['sma_20'] = df['close'].rolling(window=20).mean()
        df['ema_12'] = df['close'].ewm(span=12).mean()
        df['ema_26'] = df['close'].ewm(span=26).mean()
        
        # MACD
        df['macd'] = df['ema_12'] - df['ema_26']
        df['macd_signal'] = df['macd'].ewm(span=9).mean()
        
        # RSI (14) + additional RSI(7), RSI(21)
        delta = df['close'].diff()
        def rsi_from_delta(delta_series, period=14):
            gain = (delta_series.where(delta_series > 0, 0)).rolling(window=period).mean()
            loss = (-delta_series.where(delta_series < 0, 0)).rolling(window=period).mean()
            rs = gain / (loss.replace(0, np.nan))
            return 100 - (100 / (1 + rs))
        df['rsi'] = rsi_from_delta(delta, 14)
        df['rsi_7'] = rsi_from_delta(delta, 7)
        df['rsi_21'] = rsi_from_delta(delta, 21)
        
        # Bollinger Bands
        df['bb_middle'] = df['close'].rolling(window=20).mean()
        bb_std = df['close'].rolling(window=20).std()
        df['bb_upper'] = df['bb_middle'] + (bb_std * 2)
        df['bb_lower'] = df['bb_middle'] - (bb_std * 2)
        
        # Volume indicators
        df['volume_sma'] = df['volume'].rolling(window=20).mean()
        
        # Price changes and momentum
        df['price_change'] = df['close'].pct_change()
        df['price_change_5d'] = df['close'].pct_change(5)
        df['momentum_10'] = df['close'].pct_change(10)
        
        # ATR (14)
        tr1 = (df['high'] - df['low']).abs()
        tr2 = (df['high'] - df['close'].shift(1)).abs()
        tr3 = (df['low'] - df['close'].shift(1)).abs()
        tr = pd.concat([tr1, tr2, tr3], axis=1).max(axis=1)
        df['atr_14'] = tr.rolling(window=14).mean()
        # ATR percent of price
        df['atr_pct'] = (df['atr_14'] / df['close']).clip(lower=0)
        
        # ADX (14)
        up_move = df['high'].diff()
        down_move = -df['low'].diff()
        plus_dm = np.where((up_move > down_move) & (up_move > 0), up_move, 0.0)
        minus_dm = np.where((down_move > up_move) & (down_move > 0), down_move, 0.0)
        atr = tr.rolling(window=14).mean()
        plus_di = 100 * pd.Series(plus_dm, index=df.index).ewm(alpha=1/14, adjust=False).mean() / (atr + 1e-9)
        minus_di = 100 * pd.Series(minus_dm, index=df.index).ewm(alpha=1/14, adjust=False).mean() / (atr + 1e-9)
        dx = (np.abs(plus_di - minus_di) / (plus_di + minus_di + 1e-9)) * 100
        df['adx_14'] = pd.Series(dx, index=df.index).ewm(alpha=1/14, adjust=False).mean()
        
        # OBV
        obv = (np.sign(df['close'].diff()).fillna(0) * df['volume']).cumsum()
        df['obv'] = obv
        
        # MFI (14)
        tp = (df['high'] + df['low'] + df['close']) / 3.0
        rmf = tp * df['volume']
        pos_flow = rmf.where(tp > tp.shift(1), 0.0)
        neg_flow = rmf.where(tp < tp.shift(1), 0.0)
        pos_mf = pos_flow.rolling(14).sum()
        neg_mf = neg_flow.rolling(14).sum()
        mfr = pos_mf / (neg_mf + 1e-9)
        df['mfi_14'] = 100 - (100 / (1 + mfr))
        
        # Stochastic %K (14)
        low14 = df['low'].rolling(14).min()
        high14 = df['high'].rolling(14).max()
        df['stoch_k14'] = ((df['close'] - low14) / (high14 - low14 + 1e-9) * 100).clip(0, 100)
        
        return df
    
    def collect_all_symbols(self, days: int = 500) -> Dict[str, pd.DataFrame]:
        """Collect data for all VN30 symbols"""
        all_data = {}
        
        for symbol in self.VN30_SYMBOLS:
            try:
                df = self.collect_symbol_data(symbol, days)
                if not df.empty:
                    all_data[symbol] = df
            except Exception as e:
                logger.error(f"Error collecting {symbol}: {e}")
                continue
        
        logger.info(f"Collected data for {len(all_data)} symbols")
        return all_data
    
    def create_combined_dataset(self, all_data: Dict[str, pd.DataFrame]) -> pd.DataFrame:
        """Combine all symbol data into one dataset"""
        combined_df = pd.concat(all_data.values(), ignore_index=True)
        
        # Sort by symbol and date
        combined_df = combined_df.sort_values(['symbol', 'date']).reset_index(drop=True)
        
        # Save combined dataset
        filepath = os.path.join(self.data_dir, "vn30_combined_data.csv")
        combined_df.to_csv(filepath, index=False)
        logger.info(f"Saved combined dataset to {filepath} with {len(combined_df)} records")
        
        return combined_df


if __name__ == "__main__":
    # Collect data
    collector = VNStockDataCollector()
    
    # Test with a few symbols first
    test_symbols = ['VIC', 'VHM', 'VCB', 'FPT', 'MWG']
    
    logger.info("Starting data collection for test symbols...")
    all_data = {}
    
    for symbol in test_symbols:
        df = collector.collect_symbol_data(symbol, days=365)
        if not df.empty:
            all_data[symbol] = df
    
    if all_data:
        combined_df = collector.create_combined_dataset(all_data)
        logger.info(f"Data collection completed! Combined dataset: {len(combined_df)} records")
        print(f"Dataset shape: {combined_df.shape}")
        print(f"Columns: {list(combined_df.columns)}")
        print(f"Date range: {combined_df['date'].min()} to {combined_df['date'].max()}")
    else:
        logger.error("No data collected!")
