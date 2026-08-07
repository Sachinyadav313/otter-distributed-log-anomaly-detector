#!/usr/bin/env bash
# Reference Oracle Solution for otter/distributed-log-anomaly-detector
# Executes inside the /app container working directory

set -e

echo "=== [Oracle] Initializing directories ==="
mkdir -p /app/workdir/processed
mkdir -p /app/workdir/checkpoints
mkdir -p /app/results

echo "=== [Oracle] Running GPU-accelerated sequence anomaly detection pipeline ==="
python3 - << 'EOF'
import json
import numpy as np
import pandas as pd
import torch
import torch.nn as nn
from torch.utils.data import DataLoader, TensorDataset
from sklearn.preprocessing import StandardScaler
from sklearn.metrics import roc_auc_score, f1_score

# 1. Device configuration
device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print(f"[Oracle] Using compute device: {device}")

# 2. Load raw datasets
train_df = pd.read_parquet("/app/task_inputs/train.parquet")
val_df = pd.read_parquet("/app/task_inputs/val.parquet")

feature_cols = [c for c in train_df.columns if c.startswith("event_freq_")]

# 3. Preprocess & Normalize (fit on train only to prevent leakage)
scaler = StandardScaler()
train_features_scaled = scaler.fit_transform(train_df[feature_cols])
val_features_scaled = scaler.transform(val_df[feature_cols])

# Save processed parquet files
train_processed = train_df.copy()
val_processed = val_df.copy()
train_processed[feature_cols] = train_features_scaled
val_processed[feature_cols] = val_features_scaled

train_processed.to_parquet("/app/workdir/processed/train.parquet", index=False)
val_processed.to_parquet("/app/workdir/processed/val.parquet", index=False)
print("[Oracle] Processed parquet datasets saved.")

# 4. Convert to PyTorch tensors
X_train = torch.tensor(train_features_scaled, dtype=torch.float32)
y_train = torch.tensor(train_df["label"].values, dtype=torch.float32)

X_val = torch.tensor(val_features_scaled, dtype=torch.float32)
y_val = torch.tensor(val_df["label"].values, dtype=torch.float32)

train_dataset = TensorDataset(X_train, y_train)
train_loader = DataLoader(train_dataset, batch_size=128, shuffle=True)

# 5. Define PyTorch Classifier Architecture
class AnomalyDetector(nn.Module):
    def __init__(self, input_dim):
        super().__init__()
        self.net = nn.Sequential(
            nn.Linear(input_dim, 64),
            nn.BatchNorm1d(64),
            nn.ReLU(),
            nn.Dropout(0.2),
            nn.Linear(64, 32),
            nn.BatchNorm1d(32),
            nn.ReLU(),
            nn.Dropout(0.2),
            nn.Linear(32, 1)
        )
    
    def forward(self, x):
        return self.net(x)

model = AnomalyDetector(len(feature_cols)).to(device)

# Handle class imbalance using positive class weighting
num_pos = (y_train == 1).sum().item()
num_neg = (y_train == 0).sum().item()
pos_weight_val = max(1.0, num_neg / max(1, num_pos))
pos_weight = torch.tensor([pos_weight_val], dtype=torch.float32).to(device)

criterion = nn.BCEWithLogitsLoss(pos_weight=pos_weight)
optimizer = torch.optim.AdamW(model.parameters(), lr=1e-3, weight_decay=1e-4)

# 6. Training Loop
model.train()
for epoch in range(15):
    for batch_x, batch_y in train_loader:
        batch_x, batch_y = batch_x.to(device), batch_y.to(device)
        optimizer.zero_grad()
        logits = model(batch_x).squeeze(-1)
        loss = criterion(logits, batch_y)
        loss.backward()
        optimizer.step()

# 7. Save Best Model Checkpoint
torch.save(model.state_dict(), "/app/workdir/checkpoints/best_model.pt")
print("[Oracle] Saved checkpoint to /app/workdir/checkpoints/best_model.pt")

# 8. Evaluation & Threshold Tuning on Validation Split
model.eval()
with torch.no_grad():
    val_logits = model(X_val.to(device)).squeeze(-1)
    val_probs = torch.sigmoid(val_logits).cpu().numpy()

val_targets = y_val.numpy()
roc_auc = float(roc_auc_score(val_targets, val_probs))

# Optimal threshold sweep for maximum F1 score
best_f1 = 0.0
for thresh in np.linspace(0.1, 0.9, 81):
    preds = (val_probs >= thresh).astype(int)
    score = f1_score(val_targets, preds, zero_division=0)
    if score > best_f1:
        best_f1 = float(score)

metrics = {
    "val_roc_auc": round(roc_auc, 4),
    "val_f1": round(best_f1, 4)
}

with open("/app/results/metrics.json", "w") as f:
    json.dump(metrics, f, indent=2)

print(f"[Oracle] Validation Metrics: ROC-AUC={metrics['val_roc_auc']}, F1={metrics['val_f1']}")
EOF

echo "=== [Oracle] Execution complete ==="