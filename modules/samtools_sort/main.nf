#!/usr/bin/env nextflow

process SAMTOOLS_SORT {
  label 'process_low'
  container 'ghcr.io/bf528/samtools:latest'
  publishDir "${params.outdir}/bam", mode: 'copy', overwrite: true

  input:
  tuple val(sample_id), path(bam_unsorted)

  output: tuple val(sample_id), path("${sample_id}.sorted.bam"), emit: sorted

  shell:
  """
  set -euo pipefail
  samtools sort -@ !{task.cpus} -o "!{sample_id}.sorted.bam" "!{bam_unsorted}"
  """

  stub:
  """
  set -euo pipefail
  # create an empty, valid BAM header so Nextflow can find the file in stub runs
  samtools view -H | samtools view -b - > "!{sample_id}.sorted.bam"
  """
}
