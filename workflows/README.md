# NGS Pipeline Workflows

Multiple workflow engines supported. All use the `ngs-pipeline:latest` Docker image.

## Prerequisites

1. Build the Docker image: `docker build -t ngs-pipeline:latest ..`
2. Download test data: `../scripts/download_test_data.sh`

## Nextflow

```bash
cd nextflow
nextflow run main.nf

# With custom params
nextflow run main.nf --input "../data/input/*.fastq.gz" --reference "../data/reference/reference.fa"
```

**Install:** [Nextflow](https://www.nextflow.io/docs/latest/getstarted.html) (Java 11+)

## Snakemake

```bash
cd snakemake
snakemake --use-singularity  # or --use-conda for local tools

# With Docker
snakemake --use-singularity -s Snakefile --config container=ngs-pipeline:latest
```

**Install:** `pip install snakemake` or `conda install -c bioconda snakemake`

Note: Use `--use-singularity` with `docker://ngs-pipeline:latest` (Singularity pulls from Docker).

## Prefect

```bash
cd prefect
pip install -r requirements.txt
python ngs_flow.py

# With custom paths
python -c "from ngs_flow import ngs_pipeline; ngs_pipeline(input_dir='../data/input', output_dir='../data/output')"
```

**Install:** `pip install prefect`
