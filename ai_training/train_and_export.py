#!/usr/bin/env python3
import os
from stock_predictor_trainer import StockPredictorTrainer
from data_collector import VNStockDataCollector

BASE_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__)))
DATA_DIR = os.path.join(BASE_DIR, 'data')
MODEL_DIR = os.path.join(BASE_DIR, 'models')
COMBINED = os.path.join(DATA_DIR, 'vn30_combined_data.csv')

os.makedirs(DATA_DIR, exist_ok=True)
os.makedirs(MODEL_DIR, exist_ok=True)

if not os.path.exists(COMBINED):
    collector = VNStockDataCollector(data_dir=DATA_DIR)
    all_data = collector.collect_all_symbols(days=500)
    if not all_data:
        raise SystemExit('No data collected; please check network/API access')
    collector.create_combined_dataset(all_data)

trainer = StockPredictorTrainer(data_path=COMBINED, model_dir=MODEL_DIR)
# quick grid of a few settings
configs = [
    dict(lr=1e-3, gamma=2.0),
    dict(lr=5e-4, gamma=1.5),
]
best = None
best_acc = -1
for cfg in configs:
    hist = trainer.train_model(model_type='cnn', epochs=8, batch_size=64, sequence_length=60,
                               learning_rate=cfg['lr'], focal_gamma=cfg['gamma'])
    va = max(hist.history.get('val_accuracy', [0]))
    if va > best_acc:
        best_acc = va
        best = cfg
# retrain best longer
final_hist = trainer.train_model(model_type='cnn', epochs=12, batch_size=64, sequence_length=60,
                                 learning_rate=best['lr'], focal_gamma=best['gamma'])
# store default temperature for now; advance calibration can be added
from datetime import datetime
trainer.save_model('stock_cnn_model', extras={'temperature': 1.0, 'best_val_accuracy': float(best_acc)})
trainer.convert_to_tflite('stock_cnn_model')
# copy model info to assets for app to read
import shutil, json
info_src = os.path.join(MODEL_DIR, 'stock_cnn_model_info.json')
assets_info = os.path.join(BASE_DIR, '..', 'assets', 'models', 'model_info.json')
os.makedirs(os.path.dirname(assets_info), exist_ok=True)
shutil.copyfile(info_src, assets_info)
print('Done. TFLite & model_info copied to assets/models/')
