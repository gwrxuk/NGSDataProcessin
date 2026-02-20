/*
 * NGS Pipeline - Nextflow
 * FastQC -> BWA alignment -> SAMtools
 * Uses ngs-pipeline Docker image
 */

nextflow.enable.dsl = 2

params.input = "${projectDir}/../data/input/*.fastq.gz"
params.reference = "${projectDir}/../data/reference/reference.fa"
params.outdir = "${projectDir}/../data/output"
params.threads = 4

Channel.fromPath(params.input, checkIfExists: true)
    .set { fastq_ch }

Channel.fromPath(params.reference, checkIfExists: true)
    .first()
    .set { ref_ch }

workflow {
    fastqc(fastq_ch)
    align(fastq_ch, ref_ch)
    fastqc.out.view { "FastQC: ${it}" }
}

process fastqc {
    tag "${fastq.baseName}"
    publishDir "${params.outdir}/fastqc", mode: 'copy'

    input:
    path fastq

    output:
    path "*.{html,zip}", optional: true

    container 'ngs-pipeline:latest'

    script:
    """
    fastqc -o . -t ${params.threads} ${fastq} 2>/dev/null || true
    """
}

process align {
    tag "${fastq.baseName}"
    publishDir params.outdir, mode: 'copy'

    input:
    path fastq
    path ref

    output:
    path "*.sorted.bam"
    path "*.sorted.bam.bai"
    path "*.flagstat.txt"

    container 'ngs-pipeline:latest'

    script:
    """
    bwa index ${ref} 2>/dev/null || true
    bwa mem -t ${params.threads} ${ref} ${fastq} | samtools sort -@ ${params.threads} -o ${fastq.baseName}.sorted.bam -
    samtools index ${fastq.baseName}.sorted.bam
    samtools flagstat ${fastq.baseName}.sorted.bam > ${fastq.baseName}.flagstat.txt
    """
}
