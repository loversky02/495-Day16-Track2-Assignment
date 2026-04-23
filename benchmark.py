import pandas as pd
import numpy as np
import lightgbm as lgb
from sklearn.model_selection import train_test_split
from sklearn.metrics import roc_auc_score, accuracy_score, f1_score, precision_score, recall_score
import time
import json

print("Loading data...")
start = time.perf_counter()
df = pd.read_csv("~/ml-benchmark/creditcard.csv")
load_time = time.perf_counter() - start
print(f"Load time: {load_time:.2f}s")
print(f"Shape: {df.shape}")

X = df.drop("Class", axis=1)
y = df["Class"]

X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=42, stratify=y)

print("Training LightGBM...")
train_start = time.perf_counter()
model = lgb.LGBMClassifier(n_estimators=100, learning_rate=0.1, random_state=42, verbose=-1)
model.fit(X_train, y_train)
train_time = time.perf_counter() - train_start
print(f"Training time: {train_time:.2f}s")

y_pred_proba = model.predict_proba(X_test)[:, 1]
y_pred = model.predict(X_test)

auc = roc_auc_score(y_test, y_pred_proba)
acc = accuracy_score(y_test, y_pred)
f1 = f1_score(y_test, y_pred)
prec = precision_score(y_test, y_pred)
rec = recall_score(y_test, y_pred)

print(f"Best iteration: {model.best_iteration_}")
print(f"AUC-ROC: {auc:.4f}")
print(f"Accuracy: {acc:.4f}")
print(f"F1-Score: {f1:.4f}")
print(f"Precision: {prec:.4f}")
print(f"Recall: {rec:.4f}")

# Inference latency (single row) averaged across multiple runs
single_runs = 200
single_start = time.perf_counter()
for _ in range(single_runs):
    model.predict(X_test.iloc[:1])
single_latency = (time.perf_counter() - single_start) / single_runs * 1000

# Throughput (1000 rows) averaged across multiple runs
batch_rows = 1000
batch_runs = 100
batch_start = time.perf_counter()
for _ in range(batch_runs):
    model.predict(X_test.iloc[:batch_rows])
batch_time = (time.perf_counter() - batch_start) / (batch_runs * batch_rows) * 1000

print(f"Inference latency (1 row): {single_latency:.2f}ms")
print(f"Inference throughput (1000 rows): {batch_time:.6f}ms/row")

results = {
    "load_time_seconds": round(load_time, 2),
    "training_time_seconds": round(train_time, 2),
    "best_iteration": model.best_iteration_,
    "auc_roc": round(auc, 4),
    "accuracy": round(acc, 4),
    "f1_score": round(f1, 4),
    "precision": round(prec, 4),
    "recall": round(rec, 4),
    "inference_latency_ms": round(single_latency, 2),
    "inference_throughput_ms_per_row": round(batch_time, 6)
}

with open("benchmark_result.json", "w") as f:
    json.dump(results, f, indent=2)

print("\nSaved benchmark_result.json")
