We are debugging a high-volume distributed server cluster that is experiencing intermittent, bursty log failures. We have extracted raw HDFS server trace logs with label noise and severe class imbalance (<2% anomalies) into `/app/task_inputs/`.

Your goal is to build an end-to-end anomaly detection pipeline that processes the log sequences, trains a GPU-accelerated model, and produces calibrated anomaly probabilities.

### Requirements & Deliverables

1. **Preprocessed Data (`/app/workdir/processed/`)**
   - Clean, normalize, and save the processed training and validation splits as Parquet files to `/app/workdir/processed/train.parquet` and `/app/workdir/processed/val.parquet`.
   - Ensure feature matrices contain no NaNs, infinite values, or data leakage across splits.

2. **Model Checkpoint (`/app/workdir/checkpoints/`)**
   - Train a sequence anomaly detection model using the GPU and save your best checkpoint to `/app/workdir/checkpoints/best_model.pt`.

3. **Evaluation Metrics (`/app/results/metrics.json`)**
   - Evaluate your trained model on the validation split and save the metrics to `/app/results/metrics.json`.
   - The JSON object must contain exact numeric fields for `"val_roc_auc"` and `"val_f1"`.
   - To clear our benchmark bar, your pipeline must achieve `"val_roc_auc"` >= 0.88 and `"val_f1"` >= 0.82.