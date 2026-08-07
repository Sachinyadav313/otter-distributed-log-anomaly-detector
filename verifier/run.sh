#!/usr/bin/env bash
set -e

echo "=== [Verifier] Running automated evaluation tests ==="
pytest /app/tests/test_evaluation.py -v

echo "=== [Verifier] All tests passed! Writing reward to /logs/verifier/reward.txt ==="
mkdir -p /logs/verifier
echo "1.0" > /logs/verifier/reward.txt
echo "=== [Verifier] Verification complete ==="
