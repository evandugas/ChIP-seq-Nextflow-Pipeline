#!/usr/bin/env nextflow

process BOWTIE2_ALIGN {
  label 'process_high'
  container 'ghcr.io/bf528/bowtie2:latest'
  publishDir "${params.outdir}/bam", mode: 'copy', overwrite: true

  input:
  tuple val(sample_id), path(trimmed_fastq), path(bt2_index_files), val(bt2_prefix)

  output:
  tuple val(sample_id), path("${sample_id}.unsorted.bam"), emit: bam
  path "${sample_id}.bowtie2.log", emit: bt2log

  shell:
  """
  set -euo pipefail

  bowtie2 -p 15 \
          -x "!{bt2_prefix}" \
          -U "!{trimmed_fastq}" \
          2> "!{sample_id}.bowtie2.log" \
    | samtools view -b - > "!{sample_id}.unsorted.bam"
  """
}




