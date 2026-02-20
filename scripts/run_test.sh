#!/bin/bash
# Run full NGS pipeline test with real data

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
DATA_DIR="$PROJECT_DIR/data"

cd "$PROJECT_DIR"

echo "=========================================="
echo "  NGS Pipeline - Docker Test"
echo "=========================================="
echo ""

# Step 1: Download test data
echo "[1] Downloading test data..."
"$SCRIPT_DIR/download_test_data.sh"
echo ""

# Step 2: Build Docker image
echo "[2] Building Docker image..."
docker build -t ngs-pipeline:latest .
echo ""

# Step 3: Run pipeline
echo "[3] Running NGS pipeline..."
docker run --rm \
  -v "$DATA_DIR/input:/data/input:ro" \
  -v "$DATA_DIR/output:/data/output" \
  -v "$DATA_DIR/reference:/data/reference" \
  ngs-pipeline:latest

echo ""
echo "=========================================="
echo "  Test Complete"
echo "=========================================="
echo "Output files: $DATA_DIR/output/"
ls -la "$DATA_DIR/output/" 2>/dev/null || true
echo ""
echo "FastQC reports: $DATA_DIR/output/fastqc/"
ls -la "$DATA_DIR/output/fastqc/" 2>/dev/null || true
