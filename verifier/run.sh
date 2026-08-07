#!/usr/bin/env bash
set -e

echo "=== [Verifier] Setting up environment paths ==="
export PATH="/root/.local/bin:/opt/venv/bin:/opt/conda/bin:/app/.venv/bin:$HOME/.local/bin:$PATH"

# Ensure pytest is available (auto-install as failsafe if missing)
if ! command -v pytest &> /dev/null; then
    echo "=== [Verifier] pytest binary not in PATH, installing via pip ==="
    python3 -m pip install --quiet --no-cache-dir pytest
fi

echo "=== [Verifier] Running automated evaluation tests ==="
pytest /app/tests/test_evaluation.py -v

echo "=== [Verifier] All tests passed! Writing 1.0 reward ==="
mkdir -p /logs/verifier /verifier /app
echo "1.0" | tee /logs/verifier/reward.txt /verifier/reward.txt /app/reward.txt > /dev/null

echo "=== [Verifier] Verification complete ==="
