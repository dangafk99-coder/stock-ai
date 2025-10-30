# AI Model Training Guide for Vietnamese Stock Data

## Overview

This guide explains how to train LSTM, GRU, and CNN models with Vietnamese stock data for the Stock Prophet VN app.

## Prerequisites

### Required Tools
- Python 3.8+
- TensorFlow 2.10+
- NumPy, Pandas, Scikit-learn
- TensorFlow Lite Converter
- Jupyter Notebook (optional, for experimentation)

### Data Requirements
- 3-5 years of daily OHLCV (Open, High, Low, Close, Volume) data
- VN30 stocks preferred for training
- Data should include: date, open, high, low, close, volume

### System Requirements
- 8GB+ RAM recommended
- GPU recommended (NVIDIA with CUDA)
- 20GB+ free disk space

## Step 1: Collect Data

### Option A: Using APIs

```python
import pandas as pd
import requests
from datetime import datetime, timedelta

# Example: Using an API that provides Vietnamese stock data
# (You'll need to find/integrate with SSI, CafeF, VnExpress, etc.)

def fetch_stock_data(symbol, start_date, end_date):
    """
    Fetch historical stock data for a Vietnamese stock.
    Replace with actual API call.
    """
    # Example structure:
    # API endpoint: https://api.example.com/history
    # Params: symbol, start, end
    # Response: [{'date': '2024-01-01', 'open': 100, 'high': 101, ...}, ...]
    pass

# Fetch data for all VN30 stocks
vn30_symbols = [
    'VIC', 'VHM', 'VRE', 'VNM', 'SAB', 'GAS', 'CTG', 'BID', 'TCB', 'VCB',
    'MWG', 'FPT', 'MSN', 'PLX', 'POW', 'HPG', 'VPB', 'TPB', 'MBB', 'HDB',
    'ACB', 'STB', 'EIB', 'LPB', 'PDR', 'GEX', 'KDH', 'DPM', 'VJC', 'SSI'
]

# Fetch last 5 years (approx 1250 trading days)
end_date = datetime.now()
start_date = end_date - timedelta(days=5*365)

all_data = {}
for symbol in vn30_symbols:
    try:
        data = fetch_stock_data(symbol, start_date, end_date)
        all_data[symbol] = pd.DataFrame(data)
        print(f"✓ Fetched {len(data)} records for {symbol}")
    except Exception as e:
        print(f"✗ Error fetching {symbol}: {e}")

# Save to CSV files
import os
os.makedirs('data/stocks', exist_ok=True)
for symbol, df in all_data.items():
    df.to_csv(f'data/stocks/{symbol}.csv', index=False)
```

### Option B: Using CSV Files

If you have data as CSV files, place them in `data/stocks/` directory with format:
```
date,open,high,low,close,volume
2024-01-01,100.00,101.50,99.50,101.00,1000000
2024-01-02,101.00,102.00,100.50,101.50,1100000
...
```

## Step 2: Data Preprocessing

```python
import numpy as np
import pandas as pd
from sklearn.preprocessing import MinMaxScaler
import os

class DataPreprocessor:
    def __init__(self, lookback_period=60):
        self.lookback_period = lookback_period
        self.scalers = {}
        self.features = []

    def load_and_prepare_data(self, data_dir='data/stocks'):
        """Load all stock data and prepare for training."""
        all_data = []

        for filename in os.listdir(data_dir):
            if filename.endswith('.csv'):
                symbol = filename.replace('.csv', '')
                filepath = os.path.join(data_dir, filename)

                # Load CSV
                df = pd.read_csv(filepath)
                df['date'] = pd.to_datetime(df['date'])
                df = df.sort_values('date')

                # Calculate features
                df['returns'] = df['close'].pct_change()
                df['volume_change'] = df['volume'].pct_change()
                df['high_low_ratio'] = (df['high'] - df['low']) / df['low']
                df['close_open_ratio'] = (df['close'] - df['open']) / df['open']

                # Technical indicators
                df['sma5'] = df['close'].rolling(5).mean()
                df['sma20'] = df['close'].rolling(20).mean()
                df['rsi'] = self._calculate_rsi(df['close'])
                df['macd'] = self._calculate_macd(df['close'])

                # Handle NaN values
                df = df.fillna(method='bfill').fillna(method='ffill')

                # Normalize
                normalized_df = self._normalize_data(df, symbol)

                all_data.append((symbol, normalized_df))
                print(f"Processed {symbol}: {len(df)} records")

        return all_data

    def _calculate_rsi(self, prices, period=14):
        """Calculate Relative Strength Index."""
        delta = prices.diff()
        gain = (delta.where(delta > 0, 0)).rolling(window=period).mean()
        loss = (-delta.where(delta < 0, 0)).rolling(window=period).mean()
        rs = gain / loss
        rsi = 100 - (100 / (1 + rs))
        return rsi

    def _calculate_macd(self, prices, fast=12, slow=26):
        """Calculate MACD indicator."""
        ema_fast = prices.ewm(span=fast).mean()
        ema_slow = prices.ewm(span=slow).mean()
        macd = ema_fast - ema_slow
        return macd

    def _normalize_data(self, df, symbol):
        """Normalize data using MinMaxScaler."""
        scaler = MinMaxScaler(feature_range=(0, 1))
        features_to_scale = ['open', 'high', 'low', 'close', 'volume',
                           'sma5', 'sma20', 'rsi', 'macd']

        scaled_data = scaler.fit_transform(df[features_to_scale])
        self.scalers[symbol] = scaler

        return pd.DataFrame(
            scaled_data,
            columns=features_to_scale,
            index=df.index
        )

    def create_sequences(self, data, symbol):
        """Create sequences for LSTM/GRU training."""
        X, y = [], []

        for i in range(len(data) - self.lookback_period):
            # Input: last `lookback_period` days
            X.append(data[i:(i + self.lookback_period)])

            # Output: price direction (0=DOWN, 1=HOLD, 2=UP)
            # Based on next day's close vs today's close
            price_change = data[i + self.lookback_period, 3] - data[i + self.lookback_period - 1, 3]
            if price_change > 0.005:  # > 0.5% increase
                y.append(2)  # BUY
            elif price_change < -0.005:  # > 0.5% decrease
                y.append(0)  # SELL
            else:
                y.append(1)  # HOLD

        return np.array(X), np.array(y)

# Usage
preprocessor = DataPreprocessor(lookback_period=60)
processed_data = preprocessor.load_and_prepare_data('data/stocks')

# Combine all stocks for training
X_train, y_train = [], []
for symbol, df in processed_data:
    X, y = preprocessor.create_sequences(df.values, symbol)
    X_train.append(X)
    y_train.append(y)

X_train = np.concatenate(X_train)
y_train = np.concatenate(y_train)

print(f"Training data shape: {X_train.shape}")
print(f"Labels distribution: {np.bincount(y_train)}")
```

## Step 3: Build and Train Models

```python
import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers
from sklearn.model_selection import train_test_split

# Split data
X_train, X_test, y_train, y_test = train_test_split(
    X_train, y_train, test_size=0.2, random_state=42
)

# One-hot encode labels
y_train = keras.utils.to_categorical(y_train, num_classes=3)
y_test = keras.utils.to_categorical(y_test, num_classes=3)

### Model 1: LSTM
def build_lstm_model(input_shape):
    model = keras.Sequential([
        layers.LSTM(128, activation='relu', input_shape=input_shape, return_sequences=True),
        layers.Dropout(0.2),
        layers.LSTM(64, activation='relu', return_sequences=False),
        layers.Dropout(0.2),
        layers.Dense(32, activation='relu'),
        layers.Dropout(0.2),
        layers.Dense(3, activation='softmax')  # 3 classes: SELL, HOLD, BUY
    ])
    return model

### Model 2: GRU
def build_gru_model(input_shape):
    model = keras.Sequential([
        layers.GRU(128, activation='relu', input_shape=input_shape, return_sequences=True),
        layers.Dropout(0.2),
        layers.GRU(64, activation='relu', return_sequences=False),
        layers.Dropout(0.2),
        layers.Dense(32, activation='relu'),
        layers.Dropout(0.2),
        layers.Dense(3, activation='softmax')
    ])
    return model

### Model 3: CNN
def build_cnn_model(input_shape):
    model = keras.Sequential([
        layers.Conv1D(64, 3, activation='relu', input_shape=input_shape),
        layers.MaxPooling1D(2),
        layers.Conv1D(32, 3, activation='relu'),
        layers.MaxPooling1D(2),
        layers.Flatten(),
        layers.Dense(64, activation='relu'),
        layers.Dropout(0.2),
        layers.Dense(32, activation='relu'),
        layers.Dropout(0.2),
        layers.Dense(3, activation='softmax')
    ])
    return model

# Train models
models = {
    'lstm': build_lstm_model(X_train.shape[1:]),
    'gru': build_gru_model(X_train.shape[1:]),
    'cnn': build_cnn_model(X_train.shape[1:])
}

trained_models = {}
history = {}

for name, model in models.items():
    print(f"\n{'='*50}")
    print(f"Training {name.upper()} Model")
    print(f"{'='*50}")

    model.compile(
        optimizer='adam',
        loss='categorical_crossentropy',
        metrics=['accuracy']
    )

    h = model.fit(
        X_train, y_train,
        epochs=50,
        batch_size=32,
        validation_data=(X_test, y_test),
        callbacks=[
            keras.callbacks.EarlyStopping(
                monitor='val_loss',
                patience=10,
                restore_best_weights=True
            ),
            keras.callbacks.ReduceLROnPlateau(
                monitor='val_loss',
                factor=0.5,
                patience=5,
                min_lr=1e-7
            )
        ],
        verbose=1
    )

    trained_models[name] = model
    history[name] = h

    # Evaluate
    test_loss, test_acc = model.evaluate(X_test, y_test)
    print(f"\n{name.upper()} - Test Accuracy: {test_acc:.4f}")

    # Save model
    model.save(f'models/{name}_model.h5')
```

## Step 4: Evaluate and Compare Models

```python
import matplotlib.pyplot as plt

# Plot training history
fig, axes = plt.subplots(1, 3, figsize=(15, 4))

for idx, (name, h) in enumerate(history.items()):
    # Accuracy
    axes[idx].plot(h.history['accuracy'], label='Train')
    axes[idx].plot(h.history['val_accuracy'], label='Validation')
    axes[idx].set_title(f'{name.upper()} - Accuracy')
    axes[idx].set_xlabel('Epoch')
    axes[idx].set_ylabel('Accuracy')
    axes[idx].legend()
    axes[idx].grid(True)

plt.tight_layout()
plt.savefig('training_history.png')
plt.show()

# Compare models
print("\n" + "="*60)
print("MODEL COMPARISON")
print("="*60)

for name, model in trained_models.items():
    test_loss, test_acc = model.evaluate(X_test, y_test, verbose=0)
    predictions = model.predict(X_test)
    y_pred = np.argmax(predictions, axis=1)
    y_true = np.argmax(y_test, axis=1)

    from sklearn.metrics import precision_recall_fscore_support, confusion_matrix
    precision, recall, f1, _ = precision_recall_fscore_support(
        y_true, y_pred, average='weighted'
    )

    print(f"\n{name.upper()}:")
    print(f"  Accuracy:  {test_acc:.4f}")
    print(f"  Precision: {precision:.4f}")
    print(f"  Recall:    {recall:.4f}")
    print(f"  F1-Score:  {f1:.4f}")
    print(f"  Loss:      {test_loss:.4f}")
```

## Step 5: Convert to TensorFlow Lite

```python
# Convert to TensorFlow Lite format for mobile deployment
import tensorflow as tf

for name, model in trained_models.items():
    print(f"Converting {name} to TFLite...")

    # Convert
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    converter.target_spec.supported_ops = [
        tf.lite.OpsSet.TFLITE_BUILTINS,
        tf.lite.OpsSet.SELECT_TF_OPS
    ]
    converter.optimizations = [tf.lite.Optimize.DEFAULT]

    tflite_model = converter.convert()

    # Save
    with open(f'assets/models/stock_{name}_model.tflite', 'wb') as f:
        f.write(tflite_model)

    print(f"✓ Saved: assets/models/stock_{name}_model.tflite")

print("\nAll models converted to TensorFlow Lite format!")
```

## Step 6: Create Model Info File

```python
import json

model_info = {
    "version": "1.0",
    "created_at": datetime.now().isoformat(),
    "training_data": {
        "symbols": vn30_symbols,
        "period": "2019-2024",
        "total_records": len(X_train) + len(X_test)
    },
    "models": {
        "lstm": {
            "type": "LSTM",
            "input_shape": [60, 9],  # 60 days, 9 features
            "output_shape": [3],     # 3 classes
            "accuracy": float(trained_models['lstm'].evaluate(X_test, y_test)[1])
        },
        "gru": {
            "type": "GRU",
            "input_shape": [60, 9],
            "output_shape": [3],
            "accuracy": float(trained_models['gru'].evaluate(X_test, y_test)[1])
        },
        "cnn": {
            "type": "CNN",
            "input_shape": [60, 9],
            "output_shape": [3],
            "accuracy": float(trained_models['cnn'].evaluate(X_test, y_test)[1])
        }
    },
    "features": [
        "open", "high", "low", "close", "volume",
        "sma5", "sma20", "rsi", "macd"
    ],
    "output_classes": ["SELL", "HOLD", "BUY"],
    "lookback_period": 60,
    "temperature": 1.0,
    "notes": "Trained on VN30 stocks from 2019-2024"
}

with open('assets/models/model_info.json', 'w', encoding='utf-8') as f:
    json.dump(model_info, f, ensure_ascii=False, indent=2)

print("Model info saved!")
```

## Step 7: Deploy to App

1. Copy converted models to `assets/models/`:
   - `stock_lstm_model.tflite`
   - `stock_gru_model.tflite`
   - `stock_cnn_model.tflite`
   - `model_info.json`

2. Update `lib/services/ai_prediction_service.dart`:
   - Change model path if needed
   - Adjust feature normalization ranges based on your training data
   - Update temperature value from model_info.json

3. Rebuild and test:
```bash
flutter clean
flutter pub get
flutter run
```

## Testing the Model

```python
# Test on a sample stock
def test_prediction(symbol, model, lookback_period=60):
    # Load test data
    df = pd.read_csv(f'data/stocks/{symbol}.csv')

    # Prepare features (same as training)
    # ... (preprocessing code)

    # Get last 60 days
    last_sequence = normalized_df.values[-lookback_period:]
    last_sequence = np.expand_dims(last_sequence, axis=0)

    # Predict
    prediction = model.predict(last_sequence)
    class_idx = np.argmax(prediction)
    classes = ['SELL', 'HOLD', 'BUY']
    confidence = prediction[0][class_idx]

    print(f"{symbol}: {classes[class_idx]} (confidence: {confidence:.2%})")

# Test all symbols
for symbol in vn30_symbols:
    test_prediction(symbol, trained_models['lstm'])
```

## Performance Expectations

### Target Metrics
- **Accuracy**: > 55% (better than random 33%)
- **Precision**: > 50% per class
- **Recall**: > 40% per class
- **F1-Score**: > 0.45

### Typical Results
- LSTM: 55-65% accuracy
- GRU: 53-62% accuracy
- CNN: 52-60% accuracy

### Factors Affecting Performance
- Data quality and completeness
- Feature engineering
- Model architecture
- Hyperparameter tuning
- Training period length
- Market volatility

## Production Deployment Checklist

- [ ] Model trained and validated
- [ ] TFLite conversion successful
- [ ] Model file size < 10MB
- [ ] Inference time < 100ms
- [ ] Accuracy documented
- [ ] model_info.json updated
- [ ] App integration tested
- [ ] Real-time performance validated
- [ ] Edge cases handled
- [ ] Model versioning implemented

## Continuous Improvement

1. **Regular Retraining**: Retrain monthly with latest data
2. **A/B Testing**: Test new models against current
3. **Performance Monitoring**: Track prediction accuracy
4. **Feature Refinement**: Experiment with new indicators
5. **Architecture Optimization**: Try ensemble methods

## References

- TensorFlow Lite: https://www.tensorflow.org/lite
- Keras Documentation: https://keras.io/
- Time Series Forecasting: https://www.tensorflow.org/tutorials/structured_data/time_series
- Stock Prediction Approaches: https://arxiv.org/
