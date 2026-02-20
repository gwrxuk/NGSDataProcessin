"""
NGS Pipeline - Prefect
FastQC -> BWA alignment -> SAMtools
Uses ngs-pipeline Docker container via subprocess
"""

from pathlib import Path
from typing import Tuple

from prefect import flow, task
from prefect.tasks import task_input_hash
from datetime import timedelta

# Default paths (relative to project root)
PROJECT_ROOT = Path(__file__).resolve().parent.parent.parent
DATA_DIR = PROJECT_ROOT / "data"
INPUT_DIR = DATA_DIR / "input"
OUTPUT_DIR = DATA_DIR / "output"
REF_DIR = DATA_DIR / "reference"
CONTAINER = "ngs-pipeline:latest"


@task(cache_key_fn=task_input_hash, cache_expiration=timedelta(days=1))
def run_fastqc(fastq: Path, output_dir: Path, threads: int = 4) -> Path:
    """Run FastQC on FASTQ file."""
    import subprocess

    output_dir.mkdir(parents=True, exist_ok=True)
    cmd = [
        "docker", "run", "--rm",
        "-v", f"{fastq.parent}:/input:ro",
        "-v", f"{output_dir}:/output",
        CONTAINER,
        "fastqc", "-o", "/output", "-t", str(threads), f"/input/{fastq.name}"
    ]
    subprocess.run(cmd, check=False, capture_output=True)
    return output_dir / f"{fastq.stem.replace('.fastq', '')}_fastqc.html"


@task(cache_key_fn=task_input_hash, cache_expiration=timedelta(days=1))
def run_bwa_align(
    fastq: Path,
    reference: Path,
    output_dir: Path,
    threads: int = 4,
) -> Tuple[Path, Path]:
    """Run BWA alignment and SAMtools processing."""
    import subprocess

    output_dir.mkdir(parents=True, exist_ok=True)
    sample = fastq.stem.replace(".fastq", "").replace(".fq", "")
    bam_name = f"{sample}.sorted.bam"
    bam_path = output_dir / bam_name
    flagstat_name = f"{sample}.flagstat.txt"
    flagstat_path = output_dir / flagstat_name

    # BWA index (idempotent)
    subprocess.run(
        [
            "docker", "run", "--rm",
            "-v", f"{reference.parent}:/ref",
            "-v", f"{fastq.parent}:/input:ro",
            "-v", str(output_dir) + ":/output",
            CONTAINER,
            "sh", "-c",
            f"bwa index /ref/{reference.name} 2>/dev/null || true"
        ],
        check=True,
        capture_output=True,
    )

    # BWA mem + samtools sort
    subprocess.run(
        [
            "docker", "run", "--rm",
            "-v", f"{reference.parent}:/ref:ro",
            "-v", f"{fastq.parent}:/input:ro",
            "-v", str(output_dir) + ":/output",
            CONTAINER,
            "sh", "-c",
            f"bwa mem -t {threads} /ref/{reference.name} /input/{fastq.name} | "
            f"samtools sort -@ {threads} -o /output/{bam_name} -"
        ],
        check=True,
        capture_output=True,
    )

    # SAMtools index + flagstat
    subprocess.run(
        [
            "docker", "run", "--rm",
            "-v", str(output_dir) + ":/output",
            CONTAINER,
            "sh", "-c",
            f"samtools index /output/{bam_name} && "
            f"samtools flagstat /output/{bam_name} > /output/{flagstat_name}"
        ],
        check=True,
        capture_output=True,
    )

    return bam_path, flagstat_path


@flow(name="NGS Pipeline", log_prints=True)
def ngs_pipeline(
    input_dir: Path = INPUT_DIR,
    output_dir: Path = OUTPUT_DIR,
    reference: Path = REF_DIR / "reference.fa",
    threads: int = 4,
) -> None:
    """
    Run NGS pipeline: FastQC -> BWA -> SAMtools.
    """
    input_dir = Path(input_dir)
    output_dir = Path(output_dir)
    reference = Path(reference)
    fastqc_out = output_dir / "fastqc"

    # Discover FASTQ files
    fastq_files = list(input_dir.glob("*.fastq.gz")) or list(input_dir.glob("*.fq.gz"))
    if not fastq_files:
        print(f"No FASTQ files found in {input_dir}")
        return

    print(f"Processing {len(fastq_files)} FASTQ file(s)")

    for fastq in fastq_files:
        print(f"  -> {fastq.name}")
        run_fastqc(fastq, fastqc_out, threads)
        run_bwa_align(fastq, reference, output_dir, threads)

    print(f"Pipeline complete. Output: {output_dir}")


if __name__ == "__main__":
    ngs_pipeline()
