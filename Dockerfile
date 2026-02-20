# NGS Data Processing and Analytics Pipeline
# Tools: FastQC, BWA, SAMtools
# Base: Ubuntu 22.04 LTS

FROM ubuntu:22.04

# Prevent interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Install BWA and SAMtools from Ubuntu repos (reliable, no build issues)
# FastQC from upstream (newer version)
RUN apt-get update && apt-get install -y --no-install-recommends \
    wget \
    curl \
    unzip \
    perl \
    openjdk-11-jre-headless \
    bwa \
    samtools \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Create working directories
WORKDIR /opt
RUN mkdir -p /data/input /data/output /data/reference

# ============ FastQC (newer than Ubuntu repo) ============
ENV FASTQC_VERSION=0.12.1
RUN wget -q "https://www.bioinformatics.babraham.ac.uk/projects/fastqc/fastqc_v${FASTQC_VERSION}.zip" \
    && unzip fastqc_v${FASTQC_VERSION}.zip \
    && chmod +x FastQC/fastqc \
    && ln -sf /opt/FastQC/fastqc /usr/local/bin/fastqc \
    && rm fastqc_v${FASTQC_VERSION}.zip

# Verify installations
RUN samtools --version && which bwa && fastqc --version

# Default working directory
WORKDIR /data

# Pipeline script (copied during build)
COPY pipeline/run_pipeline.sh /opt/run_pipeline.sh
RUN chmod +x /opt/run_pipeline.sh

# Default: run pipeline. Override with docker run ... fastqc / bwa / samtools
CMD ["/opt/run_pipeline.sh"]
