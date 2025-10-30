#!/usr/bin/env python3
"""
Grid search for optimal hyperparameters in stock prediction model
"""
import os
import json
from datetime import datetime
from itertools import product
from sklearn.metrics import accuracy_score, precision_recall_fscore_support, confusion_matrix
from stock_predictor_trainer import StockPredictorTrainer

def grid_search():
    """Perform grid search to find optimal hyperparameters"""
    print("=== STOCK PREDICTION HYPERPARAMETER GRID SEARCH ===\n")
    
    # Grid search parameters
    param_grid = {
        'model_type': ['lstm', 'gru', 'cnn'],
        'sequence_length': [45, 60, 90],
        'learning_rate': [1e-4, 5e-4, 1e-3],
        'focal_gamma': [1.5, 2.0, 2.5]
    }
    
    # Fixed parameters for quick search
    fixed_params = {
        'epochs': 30,  # Quick search with fewer epochs for speed
        'batch_size': 64
    }
    
    print(f"Grid search parameters: {param_grid}")
    print(f"Fixed parameters: {fixed_params}")
    combos = list(product(*param_grid.values()))
    print(f"Total combinations: {len(combos)}\n")
    
    best_score = 0
    best_params = None
    results = []
    
    for i, combo in enumerate(combos, 1):
        mt, seq_len, lr, gamma = combo
        print(f"[{i}/{len(combos)}] Testing model={mt}, seq={seq_len}, lr={lr}, gamma={gamma}")
        
        try:
            # Initialize trainer
            # You must provide combined data path and model dir
            from train_and_export import COMBINED, MODEL_DIR
            trainer = StockPredictorTrainer(data_path=COMBINED, model_dir=MODEL_DIR)
            
            # Train model with current parameters
            trainer.train_model(
                model_type=mt,
                epochs=fixed_params['epochs'],
                batch_size=fixed_params['batch_size'],
                sequence_length=seq_len,
                learning_rate=lr,
                focal_gamma=gamma
            )
            
            # Evaluate model
            eval_results = trainer.evaluate_model()
            
            # Store results
            result = {
'model_type': mt,
                'sequence_length': seq_len,
                'learning_rate': lr,
                'focal_gamma': gamma,
                'accuracy': eval_results['accuracy'],
                'precision': eval_results['precision'],
                'recall': eval_results['recall'],
                'f1': eval_results['f1']
            }
            results.append(result)
            
            print(f"  Accuracy: {eval_results['accuracy']:.4f}")
            print(f"  F1 Score: {eval_results['f1']:.4f}")
            
            # Track best combination based on F1 score (better for imbalanced data)
            if eval_results['f1'] > best_score:
                best_score = eval_results['f1']
                best_params = {'model_type': mt, 'sequence_length': seq_len, 'learning_rate': lr, 'focal_gamma': gamma}
                print(f"  NEW BEST! F1: {best_score:.4f}")
            
            print()
            
        except Exception as e:
            print(f"  ❌ Error: {e}")
            print()
            continue
    
    # Save results
    results_file = '/Users/dang/Documents/stock_prophet_vn/ai_training/grid_search_results.json'
    with open(results_file, 'w') as f:
        json.dump({
            'search_date': datetime.now().isoformat(),
            'param_grid': param_grid,
            'fixed_params': fixed_params,
            'best_params': best_params,
            'best_f1_score': best_score,
            'all_results': results
        }, f, indent=2)
    
    print("=== GRID SEARCH COMPLETE ===")
    print(f"Best parameters: {best_params}")
    print(f"Best F1 score: {best_score:.4f}")
    print(f"Results saved to: {results_file}")
    
    return best_params, best_score

def train_final_model(best_params):
    """Train final model with best parameters and more epochs"""
    print(f"\n=== TRAINING FINAL MODEL WITH BEST PARAMS ===")
    print(f"Parameters: {best_params}")
    
    # Initialize trainer
    from train_and_export import COMBINED, MODEL_DIR
    trainer = StockPredictorTrainer(data_path=COMBINED, model_dir=MODEL_DIR)
    
    # Train with best parameters and more epochs
    trainer.train_model(
        model_type=best_params['model_type'],
        epochs=120,  # More epochs for final training
        batch_size=64,
        sequence_length=best_params['sequence_length'],
        learning_rate=best_params['learning_rate'],
        focal_gamma=best_params['focal_gamma']
    )
    
    # Evaluate final model
    eval_results = trainer.evaluate_model()
    print(f"Final model accuracy: {eval_results['accuracy']:.4f}")
    print(f"Final model F1 score: {eval_results['f1']:.4f}")
    
    # Calibrate model
    temperature = trainer.calibrate_model()
    print(f"Optimal temperature: {temperature:.4f}")
    
    # Derive model name from type
    model_name = f"stock_{best_params['model_type']}_model"
    
    # Save final model with calibration info and best params
    extras = {
        'temperature': temperature,
        'best_model_type': best_params['model_type'],
        'best_sequence_length': best_params['sequence_length'],
        'best_learning_rate': best_params['learning_rate'],
        'best_focal_gamma': best_params['focal_gamma'],
        'grid_search_f1': eval_results['f1'],
        'final_epochs': 120
    }
    
    trainer.save_model(model_name, extras=extras)
    trainer.convert_to_tflite(model_name)
    print("Final model saved, converted to TFLite, and assets updated!")
    
    return trainer, eval_results

if __name__ == "__main__":
    # Run grid search
    best_params, best_score = grid_search()
    
    if best_params:
        # Train final model with best parameters
        trainer, eval_results = train_final_model(best_params)
        print(f"\nTRAINING COMPLETE!")
        print(f"Final model location: /Users/dang/Documents/stock_prophet_vn/ai_training/models/")
    else:
        print("❌ Grid search failed to find viable parameters")