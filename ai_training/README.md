# AI training pipeline (LSTM -> TFLite)

Steps:

1) Create venv and install deps
- Python 3.10+ recommended
- Apple Silicon (M1/M2): pip install tensorflow-macos tensorflow-metal
- Intel/CPU: pip install tensorflow

Commands:
- python3 -m venv .venv && source .venv/bin/activate
- pip install -r ai_training/requirements.txt
- For M-series: pip uninstall -y tensorflow && pip install tensorflow-macos tensorflow-metal

2) Collect VN30 data (or it will fallback to mock)
- python ai_training/data_collector.py

3) Train and export TFLite to app assets
- python ai_training/train_and_export.py
- Output: assets/models/stock_lstm_model.tflite

Notes
- Model expects sequences len=60 with 15 features, normalized exactly như trong app.
- Bạn có thể thay epochs/batch_size trong train_and_export.py khi cần.
