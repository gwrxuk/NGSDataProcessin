#!/bin/bash
# Download real NGS test data from ENA (European Nucleotide Archive)
# Uses ERR164409 - E. coli sequencing run (~70MB compressed)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="$(dirname "$SCRIPT_DIR")/data"
INPUT_DIR="$DATA_DIR/input"
REF_DIR="$DATA_DIR/reference"

mkdir -p "$INPUT_DIR" "$REF_DIR"

# ENA FASTQ - E. coli sequencing (real NGS data)
ENA_RUN="ERR164409"
FASTQ_URL="https://ftp.sra.ebi.ac.uk/vol1/fastq/ERR164/ERR164409/ERR164409.fastq.gz"
FASTQ_FILE="$INPUT_DIR/ERR164409.fastq.gz"

# E. coli K12 reference genome (NCBI) - small, good for testing
REF_URL="https://ftp.ncbi.nlm.nih.gov/genomes/all/GCF/000/005/845/GCF_000005845.2_ASM584v2/GCF_000005845.2_ASM584v2_genomic.fna.gz"
REF_FILE="$REF_DIR/reference.fa"

echo "=== Downloading NGS Test Data ==="
echo ""

# Download FASTQ (expected ~67MB)
if [ "$1" = "--force" ]; then
    rm -f "$FASTQ_FILE"
fi
if [ -f "$FASTQ_FILE" ]; then
    echo "FASTQ already exists: $FASTQ_FILE ($(du -h "$FASTQ_FILE" | cut -f1))"
    echo "  (Use --force to re-download if truncated)"
else
    echo "Downloading FASTQ from ENA ($ENA_RUN)..."
    if curl -fSL -o "$FASTQ_FILE" "$FASTQ_URL"; then
        echo "  -> Downloaded: $(du -h "$FASTQ_FILE" | cut -f1)"
    else
        echo "  -> Trying alternative URL..."
        curl -fSL -o "$FASTQ_FILE" "https://ftp.sra.ebi.ac.uk/vol1/fastq/ERR164/009/ERR164409/ERR164409.fastq.gz" || \
        curl -fSL -o "$FASTQ_FILE" "http://ftp.sra.ebi.ac.uk/vol1/fastq/ERR164/ERR164409/ERR164409.fastq.gz"
    fi
fi
echo ""

# Download and decompress reference
if [ -f "$REF_FILE" ]; then
    echo "Reference already exists: $REF_FILE"
elif [ -f "${REF_FILE}.gz" ]; then
    echo "Decompressing reference..."
    gunzip -k -f "${REF_FILE}.gz" 2>/dev/null || zcat "${REF_FILE}.gz" > "$REF_FILE" && rm -f "${REF_FILE}.gz"
else
    echo "Downloading E. coli K12 reference genome..."
    if curl -fSL -o "${REF_FILE}.gz" "$REF_URL"; then
        echo "  -> Decompressing..."
        gunzip -k -f "${REF_FILE}.gz" 2>/dev/null || (zcat "${REF_FILE}.gz" > "$REF_FILE" && rm -f "${REF_FILE}.gz")
        echo "  -> Reference: $(du -h "$REF_FILE" | cut -f1)"
    else
        echo "  -> Could not download reference. Alignment will be skipped."
        echo "  -> You can manually add reference.fa to $REF_DIR"
    fi
fi
echo ""

echo "=== Data ready ==="
echo "Input:  $INPUT_DIR"
ls -la "$INPUT_DIR" 2>/dev/null || true
echo ""
echo "Reference: $REF_DIR"
ls -la "$REF_DIR" 2>/dev/null || true
