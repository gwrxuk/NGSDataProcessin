# NGS Data Processing and Analytics Pipeline

A Docker-based Next-Generation Sequencing (NGS) pipeline for quality control, alignment, and analytics. Uses real public NGS data from ENA for testing.

## Tools Included

| Tool | Version | Purpose |
|------|---------|---------|
| **FastQC** | 0.12.1 | Quality control of raw sequencing data |
| **BWA** | 0.7.17 | Read alignment to reference genome |
| **SAMtools** | 1.18 | SAM/BAM processing and statistics |

## Quick Start

```bash
# 1. Download test data (real E. coli NGS data from ENA)
./scripts/download_test_data.sh

# 2. Build and run full pipeline
./scripts/run_test.sh
```

## Manual Usage

### Build the image

```bash
docker build -t ngs-pipeline:latest .
```

### Run the pipeline

```bash
# Ensure data/input and data/reference are populated
# Note: reference dir needs write access for BWA index files
docker run --rm \
  -v $(pwd)/data/input:/data/input:ro \
  -v $(pwd)/data/output:/data/output \
  -v $(pwd)/data/reference:/data/reference \
  ngs-pipeline:latest
```

### Using docker-compose

```bash
./scripts/download_test_data.sh
docker-compose up
```

### Run individual tools

```bash
# FastQC only
docker run --rm -v $(pwd)/data/input:/data/input -v $(pwd)/data/output:/data/output \
  ngs-pipeline:latest fastqc -o /data/output/fastqc /data/input/ERR164409.fastq.gz

# BWA help
docker run --rm ngs-pipeline:latest bwa

# SAMtools
docker run --rm ngs-pipeline:latest samtools --version
```

## Pipeline Steps

1. **FastQC** – Generates quality reports (HTML + ZIP) in `data/output/fastqc/`
2. **BWA index** – Indexes reference genome (cached after first run)
3. **BWA mem** – Aligns reads to reference
4. **SAMtools** – Sorts, indexes BAM, and produces flagstat statistics

## Test Data

- **FASTQ**: ERR164409 from ENA (~70MB) – real E. coli sequencing data
- **Reference**: E. coli K12 (GCF_000005845.2) from NCBI

If FastQC reports "truncated file", the download may be incomplete. Re-download with: `./scripts/download_test_data.sh --force`

## Output Structure

```
data/output/
├── fastqc/           # FastQC HTML and ZIP reports
├── *.sorted.bam      # Aligned, sorted BAM files
├── *.sorted.bam.bai  # BAM index
└── *.flagstat.txt   # Alignment statistics
```

## Workflow Engines

The same pipeline is available in **Prefect**, **Nextflow**, and **Snakemake**:

| Engine | Path | Run |
|--------|------|-----|
| **Prefect** | `workflows/prefect/` | `python ngs_flow.py` |
| **Nextflow** | `workflows/nextflow/` | `nextflow run main.nf` |
| **Snakemake** | `workflows/snakemake/` | `snakemake --use-singularity` |

See [workflows/README.md](workflows/README.md) for details.

## Requirements

- Docker 20.10+
- ~2GB disk for image + test data
- 4GB RAM recommended for alignment

**Workflow engines (optional):**
- Prefect: `pip install -r workflows/prefect/requirements.txt`
- Nextflow: [nextflow.io](https://nextflow.io)
- Snakemake: `pip install snakemake` (Apptainer/Singularity for containers)
