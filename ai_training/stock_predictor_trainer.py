import pandas as pd
import numpy as np
from sklearn.preprocessing import LabelEncoder
from sklearn.model_selection import train_test_split
from sklearn.metrics import accuracy_score, precision_score, recall_score, f1_score
import tensorflow as tf
from tensorflow.keras.models import Sequential
from tensorflow.keras.layers import LSTM, GRU, Dense, Dropout, BatchNormalization
from tensorflow.keras.optimizers import Adam
from tensorflow.keras.callbacks import EarlyStopping, ReduceLROnPlateau, ModelCheckpoint
import matplotlib.pyplot as plt
import seaborn as sns
from datetime import datetime
import os
import joblib
import logging

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

class StockPredictorTrainer:
    """Train LSTM/GRU models for Vietnamese stock prediction"""
    
    def __init__(self, data_path: str, model_dir: str = "models"):
        """Initialize trainer
        
        Args:
            data_path: Path to the combined dataset CSV
            model_dir: Directory to save trained models
        """
        self.data_path = data_path
        self.model_dir = model_dir
        os.makedirs(model_dir, exist_ok=True)
        
        self.label_encoder = LabelEncoder()
        self.model = None
        
    def load_and_prepare_data(self) -> pd.DataFrame:
        """Load and prepare the dataset"""
        logger.info(f"Loading data from {self.data_path}")
        
        df = pd.read_csv(self.data_path)
        df['date'] = pd.to_datetime(df['date'])
        
        # Remove rows with NaN values
        df = df.dropna()
        
        # Sort by symbol and date
        df = df.sort_values(['symbol', 'date']).reset_index(drop=True)
        
        logger.info(f"Loaded data: {len(df)} records, {len(df['symbol'].unique())} symbols")
        logger.info(f"Date range: {df['date'].min()} to {df['date'].max()}")
        
        return df
    
    def create_target_labels(self, df: pd.DataFrame) -> pd.DataFrame:
        """Create target labels for prediction
        
        Labels:
        0: SELL (price will decrease > 2%)
        1: HOLD (price will stay within ±2%)  
        2: BUY (price will increase > 2%)
        """
        df = df.copy()
        
        # Calculate future returns (next 3 days)
        df['future_return'] = df.groupby('symbol')['close'].pct_change(3).shift(-3)
        
        # Create labels based on future returns
        conditions = [
            df['future_return'] < -0.02,  # SELL
            (df['future_return'] >= -0.02) & (df['future_return'] <= 0.02),  # HOLD
            df['future_return'] > 0.02   # BUY
        ]
        
        labels = [0, 1, 2]  # SELL, HOLD, BUY
        df['target'] = np.select(conditions, labels, default=1)
        
        # Remove rows without future data
        df = df.dropna(subset=['future_return']).copy()
        
        logger.info(f"Target distribution:")
        logger.info(f"SELL (0): {(df['target'] == 0).sum()}")
        logger.info(f"HOLD (1): {(df['target'] == 1).sum()}")  
        logger.info(f"BUY (2): {(df['target'] == 2).sum()}")
        
        return df
    
    def prepare_features(self, df: pd.DataFrame) -> np.ndarray:
        """Prepare features and normalize to match app preprocessing"""
        df = df.copy()
        # Ensure indicators exist (if data was not pre-computed)
        required = {'sma_5','sma_20','ema_12','ema_26','macd','macd_signal','rsi','bb_upper','bb_middle','bb_lower','volume_sma','price_change','price_change_5d','atr_pct','obv','stoch_k14','adx_14','rsi_7','rsi_21','momentum_10','mfi_14'}
        if not required <= set(df.columns):
            logger.info('Indicators missing — recomputing indicators in trainer')
            # Moving averages
            df['sma_5'] = df['close'].rolling(window=5).mean()
            df['sma_20'] = df['close'].rolling(window=20).mean()
            df['ema_12'] = df['close'].ewm(span=12).mean()
            df['ema_26'] = df['close'].ewm(span=26).mean()
            # MACD
            df['macd'] = df['ema_12'] - df['ema_26']
            df['macd_signal'] = df['macd'].ewm(span=9).mean()
            # RSI family
            delta = df['close'].diff()
            def rsi_from_delta(delta_series, period=14):
                gain = (delta_series.where(delta_series > 0, 0)).rolling(window=period).mean()
                loss = (-delta_series.where(delta_series < 0, 0)).rolling(window=period).mean()
                rs = gain / (loss.replace(0, np.nan))
                return 100 - (100 / (1 + rs))
            df['rsi'] = rsi_from_delta(delta, 14)
            df['rsi_7'] = rsi_from_delta(delta, 7)
            df['rsi_21'] = rsi_from_delta(delta, 21)
            # Bollinger
            df['bb_middle'] = df['close'].rolling(window=20).mean()
            bb_std = df['close'].rolling(window=20).std()
            df['bb_upper'] = df['bb_middle'] + (bb_std * 2)
            df['bb_lower'] = df['bb_middle'] - (bb_std * 2)
            # Volume
            df['volume_sma'] = df['volume'].rolling(window=20).mean()
            # Price change + momentum
            df['price_change'] = df['close'].pct_change()
            df['price_change_5d'] = df['close'].pct_change(5)
            df['momentum_10'] = df['close'].pct_change(10)
            # ATR / ADX
            tr1 = (df['high'] - df['low']).abs()
            tr2 = (df['high'] - df['close'].shift(1)).abs()
            tr3 = (df['low'] - df['close'].shift(1)).abs()
            tr = pd.concat([tr1, tr2, tr3], axis=1).max(axis=1)
            df['atr_14'] = tr.rolling(window=14).mean()
            df['atr_pct'] = (df['atr_14'] / df['close']).clip(lower=0)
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
            df['obv'] = (np.sign(df['close'].diff()).fillna(0) * df['volume']).cumsum()
            # MFI
            tp = (df['high'] + df['low'] + df['close']) / 3.0
            rmf = tp * df['volume']
            pos_flow = rmf.where(tp > tp.shift(1), 0.0)
            neg_flow = rmf.where(tp < tp.shift(1), 0.0)
            pos_mf = pos_flow.rolling(14).sum()
            neg_mf = neg_flow.rolling(14).sum()
            mfr = pos_mf / (neg_mf + 1e-9)
            df['mfi_14'] = 100 - (100 / (1 + mfr))
            # Stochastic %K
            low14 = df['low'].rolling(14).min()
            high14 = df['high'].rolling(14).max()
            df['stoch_k14'] = ((df['close'] - low14) / (high14 - low14 + 1e-9) * 100).clip(0, 100)
        
        df = df.fillna(method='bfill').fillna(method='ffill')
        
        def norm(val, lo, hi):
            return np.clip((val - lo) / (hi - lo + 1e-9), 0.0, 1.0)
        
        features = np.stack([
            norm(df['close'].values, 1000, 1_000_000),            # 0
            norm(df['volume'].values, 0, 50_000_000),              # 1
            norm(df['sma_5'].values, 1000, 1_000_000),             # 2
            norm(df['sma_20'].values, 1000, 1_000_000),            # 3
            norm(df['ema_12'].values, 1000, 1_000_000),            # 4
            norm(df['ema_26'].values, 1000, 1_000_000),            # 5
            norm(df['macd'].values, -10_000, 10_000),              # 6
            norm(df['macd_signal'].values, -10_000, 10_000),       # 7
            norm(df['rsi'].values, 0, 100),                        # 8
            norm(df['bb_upper'].values, 1000, 1_000_000),          # 9
            norm(df['bb_middle'].values, 1000, 1_000_000),         # 10
            norm(df['bb_lower'].values, 1000, 1_000_000),          # 11
            norm(df['volume_sma'].values, 0, 50_000_000),          # 12
            norm(df['price_change'].values, -0.1, 0.1),            # 13
            norm(df['price_change_5d'].values, -0.2, 0.2),         # 14
            norm(df['atr_pct'].values, 0.0, 0.2),                  # 15
            norm(df['obv'].values, -1_000_000_000, 1_000_000_000), # 16
            norm(df['stoch_k14'].values, 0, 100),                  # 17
            norm(df['adx_14'].values, 0, 100),                     # 18
            norm(df['rsi_7'].values, 0, 100),                      # 19
            norm(df['rsi_21'].values, 0, 100),                     # 20
            norm(df['momentum_10'].values, -0.2, 0.2),             # 21
            norm(df['mfi_14'].values, 0, 100),                     # 22
        ], axis=1)  # shape (N, 23)
        
        return features.astype(np.float32)
    
    def create_sequences_by_symbol(self, df: pd.DataFrame, features: np.ndarray, targets: np.ndarray,
                                   sequence_length: int = 60) -> tuple:
        """Create sequences per symbol to avoid cross-symbol leakage; also return end dates for time split"""
        X, y, dates = [], [], []
        symbols = df['symbol'].values
        dates_all = pd.to_datetime(df['date']).values
        start_idx = 0
        while start_idx < len(df):
            sym = symbols[start_idx]
            # find contiguous block for this symbol
            end_idx = start_idx
            while end_idx < len(df) and symbols[end_idx] == sym:
                end_idx += 1
            # build sequences within [start_idx, end_idx)
            for i in range(start_idx + sequence_length, end_idx):
                X.append(features[i-sequence_length:i])
                y.append(targets[i])
                dates.append(dates_all[i])
            start_idx = end_idx
        return np.array(X), np.array(y), np.array(dates)
    
    def build_lstm_model(self, input_shape: tuple, num_classes: int = 3) -> Sequential:
        """Build LSTM model architecture"""
        model = Sequential([
            # First LSTM layer
            LSTM(128, return_sequences=True, input_shape=input_shape),
            Dropout(0.2),
            BatchNormalization(),
            
            # Second LSTM layer
            LSTM(64, return_sequences=True),
            Dropout(0.2),
            BatchNormalization(),
            
            # Third LSTM layer
            LSTM(32, return_sequences=False),
            Dropout(0.2),
            
            # Dense layers
            Dense(50, activation='relu'),
            Dropout(0.3),
            Dense(25, activation='relu'),
            Dropout(0.2),
            
            # Output layer
            Dense(num_classes, activation='softmax')
        ])
        
        return model
    
    def build_gru_model(self, input_shape: tuple, num_classes: int = 3) -> Sequential:
        """Build GRU model architecture"""
        model = Sequential([
            # First GRU layer
            GRU(128, return_sequences=True, input_shape=input_shape),
            Dropout(0.2),
            BatchNormalization(),
            
            # Second GRU layer
            GRU(64, return_sequences=True),
            Dropout(0.2),
            BatchNormalization(),
            
            # Third GRU layer
            GRU(32, return_sequences=False),
            Dropout(0.2),
            
            # Dense layers
            Dense(50, activation='relu'),
            Dropout(0.3),
            Dense(25, activation='relu'),
            Dropout(0.2),
            
            # Output layer
            Dense(num_classes, activation='softmax')
        ])
        
        return model
    
    def build_cnn_model(self, input_shape: tuple, num_classes: int = 3) -> Sequential:
        """Build a lightweight 1D CNN model compatible with pure TFLite ops"""
        from tensorflow.keras.layers import Conv1D, GlobalAveragePooling1D
        model = Sequential([
            Conv1D(64, kernel_size=5, activation='relu', padding='same', input_shape=input_shape),
            BatchNormalization(),
            Dropout(0.2),
            Conv1D(64, kernel_size=5, activation='relu', padding='same'),
            BatchNormalization(),
            Dropout(0.2),
            Conv1D(32, kernel_size=3, activation='relu', padding='same'),
            GlobalAveragePooling1D(),
            Dense(64, activation='relu'),
            Dropout(0.3),
            Dense(32, activation='relu'),
            Dropout(0.2),
            Dense(num_classes, activation='softmax'),
        ])
        return model
    
    def train_model(self, model_type: str = 'lstm', epochs: int = 100, 
                   batch_size: int = 32, sequence_length: int = 60,
                   learning_rate: float = 1e-3, focal_gamma: float = 2.0):
        """Train the model"""
        
        # Load and prepare data
        df = self.load_and_prepare_data()
        df = self.create_target_labels(df)
        
        # Prepare features and targets
        features = self.prepare_features(df)
        targets = df['target'].values
        
        # Features already normalized with fixed bounds
        features_norm = features
        
        # Create sequences per symbol and keep dates for chronological split
        X, y, seq_dates = self.create_sequences_by_symbol(df, features_norm, targets, sequence_length)
        
        logger.info(f"Sequence data shape: X={X.shape}, y={y.shape}")
        
        # Chronological split by date (80/20)
        order = np.argsort(seq_dates)
        X = X[order]
        y = y[order]
        split_idx = int(0.8 * len(X))
        X_train, X_test = X[:split_idx], X[split_idx:]
        y_train, y_test = y[:split_idx], y[split_idx:]
        
        # Convert to categorical
        y_train_cat = tf.keras.utils.to_categorical(y_train, num_classes=3)
        y_test_cat = tf.keras.utils.to_categorical(y_test, num_classes=3)
        
        # Optional focal loss and class weights to address imbalance
        from sklearn.utils.class_weight import compute_class_weight
        classes = np.array([0,1,2])
        cw = compute_class_weight(class_weight='balanced', classes=classes, y=y_train)
        class_weights = {i: float(cw[i]) for i in range(len(classes))}
        
        def focal_loss(gamma=2.0, alpha=None):
            alpha_v = tf.constant(alpha if alpha is not None else [1.0,1.0,1.0], dtype=tf.float32)
            def loss(y_true, y_pred):
                y_true = tf.cast(y_true, tf.float32)
                y_pred = tf.clip_by_value(y_pred, 1e-7, 1.0 - 1e-7)
                cross_entropy = -y_true * tf.math.log(y_pred)
                weights = tf.pow(1 - y_pred, gamma)
                alpha_w = tf.reduce_sum(alpha_v * y_true, axis=-1, keepdims=True)
                return tf.reduce_mean(tf.reduce_sum(alpha_w * weights * cross_entropy, axis=-1))
            return loss
        
        focal = focal_loss(gamma=focal_gamma, alpha=cw / np.sum(cw))
        
        # Build model
        input_shape = (X_train.shape[1], X_train.shape[2])
        
        mt = model_type.lower()
        if mt == 'lstm':
            self.model = self.build_lstm_model(input_shape)
            model_name = 'stock_lstm_model'
        elif mt == 'gru':
            self.model = self.build_gru_model(input_shape)
            model_name = 'stock_gru_model'
        else:
            self.model = self.build_cnn_model(input_shape)
            model_name = 'stock_cnn_model'
        
        # Compile model
        self.model.compile(
            optimizer=Adam(learning_rate=learning_rate),
            loss=focal,
            metrics=['accuracy']
        )
        
        logger.info(f"Model architecture:")
        self.model.summary()
        
        # Callbacks
        callbacks = [
            EarlyStopping(
                monitor='val_loss',
                patience=15,
                restore_best_weights=True
            ),
            ReduceLROnPlateau(
                monitor='val_loss',
                factor=0.5,
                patience=8,
                min_lr=0.0001
            ),
            ModelCheckpoint(
                filepath=os.path.join(self.model_dir, f'{model_name}_best.h5'),
                monitor='val_accuracy',
                save_best_only=True
            )
        ]
        
        # Train model
        logger.info("Starting training...")
        history = self.model.fit(
            X_train, y_train_cat,
            epochs=epochs,
            batch_size=batch_size,
            validation_data=(X_test, y_test_cat),
            callbacks=callbacks,
            verbose=1,
            class_weight=class_weights
        )
        
        # Stash validation set for evaluation/calibration
        self._last_val = (X_test, y_test, y_test_cat)
        
        # Evaluate model
        self.evaluate_model()
        
        # Save model and preprocessing objects
        self.save_model(model_name)
        
        # Plot training history
        self.plot_training_history(history)
        
        return history
    
    def evaluate_model(self, X_test: np.ndarray | None = None, y_test: np.ndarray | None = None, y_test_cat: np.ndarray | None = None):
        """Evaluate model performance; uses last validation set if not provided"""
        if X_test is None or y_test is None:
            if not hasattr(self, '_last_val'):
                raise ValueError('No validation data available. Train the model first or pass X_test/y_test.')
            X_test, y_test, y_test_cat = self._last_val
        
        # Predictions
        y_pred_prob = self.model.predict(X_test)
        y_pred = np.argmax(y_pred_prob, axis=1)
        
        # Calculate metrics
        accuracy = accuracy_score(y_test, y_pred)
        precision = precision_score(y_test, y_pred, average='weighted')
        recall = recall_score(y_test, y_pred, average='weighted')
        f1 = f1_score(y_test, y_pred, average='weighted')
        
        logger.info(f"Model Performance:")
        logger.info(f"Accuracy: {accuracy:.4f}")
        logger.info(f"Precision: {precision:.4f}")
        logger.info(f"Recall: {recall:.4f}")
        logger.info(f"F1-Score: {f1:.4f}")
        
        # Confusion Matrix
        from sklearn.metrics import confusion_matrix, classification_report
        
        cm = confusion_matrix(y_test, y_pred)
        
        plt.figure(figsize=(8, 6))
        sns.heatmap(cm, annot=True, fmt='d', cmap='Blues',
                   xticklabels=['SELL', 'HOLD', 'BUY'],
                   yticklabels=['SELL', 'HOLD', 'BUY'])
        plt.title('Confusion Matrix')
        plt.ylabel('True Label')
        plt.xlabel('Predicted Label')
        plt.tight_layout()
        plt.savefig(os.path.join(self.model_dir, 'confusion_matrix.png'))
        plt.close()
        
        # Classification report
        report = classification_report(y_test, y_pred, 
                                     target_names=['SELL', 'HOLD', 'BUY'])
        logger.info(f"Classification Report:\n{report}")
        
        return {
            'accuracy': float(accuracy),
            'precision': float(precision),
            'recall': float(recall),
            'f1': float(f1)
        }
    
    def plot_training_history(self, history):
        """Plot training history"""
        fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(12, 4))
        
        # Accuracy
        ax1.plot(history.history['accuracy'], label='Training Accuracy')
        ax1.plot(history.history['val_accuracy'], label='Validation Accuracy')
        ax1.set_title('Model Accuracy')
        ax1.set_xlabel('Epoch')
        ax1.set_ylabel('Accuracy')
        ax1.legend()
        
        # Loss
        ax2.plot(history.history['loss'], label='Training Loss')
        ax2.plot(history.history['val_loss'], label='Validation Loss')
        ax2.set_title('Model Loss')
        ax2.set_xlabel('Epoch')
        ax2.set_ylabel('Loss')
        ax2.legend()
        
        plt.tight_layout()
        plt.savefig(os.path.join(self.model_dir, 'training_history.png'))
        plt.close()
    
    def save_model(self, model_name: str, extras: dict | None = None):
        """Save model and preprocessing objects"""
        
        # Save Keras model
        model_path = os.path.join(self.model_dir, f'{model_name}.h5')
        self.model.save(model_path)
        logger.info(f"Model saved to {model_path}")
        
        # Save model info
        info = {
            'model_type': model_name,
            'features': [
                'close', 'volume', 'sma_5', 'sma_20', 'ema_12', 'ema_26',
                'macd', 'macd_signal', 'rsi', 'bb_upper', 'bb_middle', 'bb_lower',
                'volume_sma', 'price_change', 'price_change_5d',
                'atr_pct', 'obv', 'stoch_k14',
                'adx_14', 'rsi_7', 'rsi_21', 'momentum_10', 'mfi_14'
            ],
            'sequence_length': 60,
            'num_classes': 3,
            'labels': {0: 'SELL', 1: 'HOLD', 2: 'BUY'},
            'threshold': 0.45,
            'trained_date': datetime.now().isoformat(),
            **(extras or {})
        }
        
        import json
        info_path = os.path.join(self.model_dir, f'{model_name}_info.json')
        with open(info_path, 'w') as f:
            json.dump(info, f, indent=2)
        logger.info(f"Model info saved to {info_path}")
    
    def convert_to_tflite(self, model_name: str):
        """Convert trained model to TensorFlow Lite"""
        model_path = os.path.join(self.model_dir, f'{model_name}.h5')
        
        if not os.path.exists(model_path):
            logger.error(f"Model {model_path} not found!")
            return
        
        # Load model with custom objects
        def focal_loss(gamma=2.0, alpha=None):
            alpha_v = tf.constant(alpha if alpha is not None else [1.0,1.0,1.0], dtype=tf.float32)
            def loss(y_true, y_pred):
                y_true = tf.cast(y_true, tf.float32)
                y_pred = tf.clip_by_value(y_pred, 1e-7, 1.0 - 1e-7)
                cross_entropy = -y_true * tf.math.log(y_pred)
                weights = tf.pow(1 - y_pred, gamma)
                alpha_w = tf.reduce_sum(alpha_v * y_true, axis=-1, keepdims=True)
                return tf.reduce_mean(tf.reduce_sum(alpha_w * weights * cross_entropy, axis=-1))
            return loss
        
        with tf.keras.utils.custom_object_scope({'loss': focal_loss()}):
            model = tf.keras.models.load_model(model_path)
        
        # Convert to TFLite
        converter = tf.lite.TFLiteConverter.from_keras_model(model)
        converter.optimizations = [tf.lite.Optimize.DEFAULT]
        # Enable select TF ops to support TensorList ops in LSTM graphs
        converter.target_spec.supported_ops = [
            tf.lite.OpsSet.TFLITE_BUILTINS,
            tf.lite.OpsSet.SELECT_TF_OPS,
        ]
        # Avoid lowering TensorList ops which breaks on some TF versions
        try:
            converter._experimental_lower_tensor_list_ops = False  # type: ignore[attr-defined]
        except Exception:
            pass
        
        tflite_model = converter.convert()
        
        # Save TFLite model
        tflite_path = os.path.join(self.model_dir, f'{model_name}.tflite')
        with open(tflite_path, 'wb') as f:
            f.write(tflite_model)
        
        logger.info(f"TFLite model saved to {tflite_path}")
        
        # Also copy to app assets for immediate use
        app_assets_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'assets', 'models'))
        try:
            os.makedirs(app_assets_dir, exist_ok=True)
            # Copy TFLite with its own name
            app_named_model_path = os.path.join(app_assets_dir, f'{os.path.basename(tflite_path)}')
            with open(app_named_model_path, 'wb') as f:
                f.write(tflite_model)
            logger.info(f"Copied TFLite model to {app_named_model_path}")
            
            # Also copy as stock_lstm_model.tflite for backward compatibility if different
            compat_path = os.path.join(app_assets_dir, 'stock_lstm_model.tflite')
            if os.path.basename(tflite_path) != 'stock_lstm_model.tflite':
                with open(compat_path, 'wb') as f:
                    f.write(tflite_model)
                logger.info(f"Copied TFLite model to {compat_path} (compat)")
            
            # Copy corresponding model_info.json as a generic name for app usage
            info_src = os.path.join(self.model_dir, f"{model_name}_info.json")
            if os.path.exists(info_src):
                info_dst = os.path.join(app_assets_dir, 'model_info.json')
                with open(info_src, 'rb') as src, open(info_dst, 'wb') as dst:
                    dst.write(src.read())
                logger.info(f"Copied model info to {info_dst}")
        except Exception as e:
            logger.warning(f"Could not copy TFLite/model info to app assets: {e}")
        
        # Test TFLite model
        self.test_tflite_model(tflite_path)
    
    def test_tflite_model(self, tflite_path: str):
        """Test TFLite model inference"""
        # Load TFLite model
        interpreter = tf.lite.Interpreter(model_path=tflite_path)
        interpreter.allocate_tensors()
        
        # Get input and output details
        input_details = interpreter.get_input_details()
        output_details = interpreter.get_output_details()
        
        # Test with dummy data
        input_shape = input_details[0]['shape']
        test_input = np.random.random(input_shape).astype(np.float32)
        
        interpreter.set_tensor(input_details[0]['index'], test_input)
        interpreter.invoke()
        
        output = interpreter.get_tensor(output_details[0]['index'])
        
        logger.info(f"TFLite test successful!")
        logger.info(f"Input shape: {input_shape}")
        logger.info(f"Output shape: {output.shape}")
        logger.info(f"Sample prediction: {output[0]}")


    def calibrate_model(self, temperatures: list[float] | None = None) -> float:
        """Calibrate probability temperature on validation set via power scaling.
        Returns best temperature (T)."""
        if not hasattr(self, '_last_val'):
            raise ValueError('No validation data to calibrate on. Train first.')
        X_val, y_val, _ = self._last_val
        probs = self.model.predict(X_val)
        y_true = y_val.astype(int)
        if temperatures is None:
            temperatures = [0.5, 0.75, 1.0, 1.25, 1.5]
        best_T = 1.0
        best_nll = float('inf')
        for T in temperatures:
            # Power scaling on probabilities approximates temperature scaling
            pT = np.power(probs, 1.0 / T)
            pT = pT / np.clip(pT.sum(axis=1, keepdims=True), 1e-9, None)
            # Negative log likelihood
            n = len(y_true)
            nll = -np.log(np.clip(pT[np.arange(n), y_true], 1e-9, 1.0)).mean()
            if nll < best_nll:
                best_nll = nll
                best_T = T
        return float(best_T)

if __name__ == "__main__":
    # Check if data exists
    data_path = "data/vn30_combined_data.csv"
    
    if not os.path.exists(data_path):
        logger.error(f"Data file {data_path} not found!")
        logger.info("Please run data_collector.py first to collect training data.")
        exit(1)
    
    # Train models
    trainer = StockPredictorTrainer(data_path)
    
    # Train LSTM model
    logger.info("Training LSTM model...")
    trainer.train_model(model_type='lstm', epochs=50, batch_size=32)
    trainer.convert_to_tflite('stock_lstm_model')
    
    # Train GRU model  
    logger.info("Training GRU model...")
    trainer.train_model(model_type='gru', epochs=50, batch_size=32)
    trainer.convert_to_tflite('stock_gru_model')
    
    logger.info("Training completed!")