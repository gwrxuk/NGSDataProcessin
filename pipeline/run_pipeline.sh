#!/bin/bash
# NGS Pipeline: FastQC -> BWA alignment -> SAMtools processing
# Usage: run_pipeline.sh [fastq_file] [reference_fasta] [threads]

set -e

THREADS=${3:-4}
INPUT_DIR="/data/input"
OUTPUT_DIR="/data/output"
REF_DIR="/data/reference"

# Resolve input: use arg or auto-discover first FASTQ in input dir
if [ -n "$1" ] && [ "$1" != "--help" ] && [ "$1" != "-h" ]; then
    FASTQ="$1"
else
    FASTQ=$(find "$INPUT_DIR" -name "*.fastq*" -type f 2>/dev/null | head -1)
fi

# Show usage if --help or no input found
if [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
    echo "NGS Pipeline - FastQC, BWA, SAMtools"
    echo ""
    echo "Usage:"
    echo "  run_pipeline.sh                    # Run on first FASTQ in /data/input"
    echo "  run_pipeline.sh <fastq> [ref] [n]  # Run on specific file"
    echo ""
    echo "Environment:"
    echo "  INPUT_DIR:  $INPUT_DIR"
    echo "  OUTPUT_DIR: $OUTPUT_DIR"
    echo "  REF_DIR:    $REF_DIR"
    exit 0
fi

REF="${2:-$REF_DIR/reference.fa}"
mkdir -p "$OUTPUT_DIR"

if [ -z "$FASTQ" ] || [ ! -f "$FASTQ" ]; then
    echo "Error: No FASTQ file found. Mount data to $INPUT_DIR or pass as argument."
    exit 1
fi

echo "=== NGS Pipeline ==="
echo "Input:  $FASTQ"
echo "Ref:    $REF"
echo "Threads: $THREADS"
echo "Output: $OUTPUT_DIR"
echo ""

# Step 1: FastQC
echo "[1/4] Running FastQC..."
mkdir -p "$OUTPUT_DIR/fastqc"
fastqc -o "$OUTPUT_DIR/fastqc" -t "$THREADS" "$FASTQ" 2>/dev/null || true
echo "  -> FastQC report in $OUTPUT_DIR/fastqc/"
echo ""

# Step 2: BWA index (if reference exists and not indexed)
if [ -f "$REF" ]; then
    if [ ! -f "${REF}.bwt" ]; then
        echo "[2/4] Indexing reference genome..."
        bwa index "$REF"
    else
        echo "[2/4] Reference already indexed."
    fi

    # Step 3: BWA alignment
    echo "[3/4] Aligning reads with BWA..."
    BAM_BASE="$OUTPUT_DIR/$(basename "$FASTQ" .fastq.gz)"
    BAM_BASE="${BAM_BASE%.fastq}"
    bwa mem -t "$THREADS" "$REF" "$FASTQ" 2>/dev/null | samtools sort -@ "$THREADS" -o "${BAM_BASE}.sorted.bam" -

    # Step 4: SAMtools stats
    echo "[4/4] Generating alignment statistics..."
    samtools index "${BAM_BASE}.sorted.bam"
    samtools flagstat "${BAM_BASE}.sorted.bam" > "${BAM_BASE}.flagstat.txt"
    echo ""
    echo "=== Alignment Statistics ==="
    cat "${BAM_BASE}.flagstat.txt"
else
    echo "[2-4] Skipping alignment (no reference at $REF)"
    echo "  To run alignment, provide reference.fa in $REF_DIR"
fi

echo ""
echo "=== Pipeline complete ==="
