#!/usr/bin/env nextflow

process SAMTOOLS_INDEX {
  label 'process_single'
  container 'ghcr.io/bf528/samtools:latest'
  publishDir "${params.outdir}/bam", mode: 'copy', overwrite: true

  input:
  tuple val(sample_id), path(bam_sorted)

  output: 
  tuple val(sample_id), path("${sample_id}.sorted.bam.bai"), emit: bai


  shell:
  """
  set -euo pipefail
  # sanity check
  [[ -s "!{bam_sorted}" ]] || { echo "Missing BAM: !{bam_sorted}" >&2; exit 1; }

  # force exact output name so it matches the declaration
  samtools index -@ !{task.cpus} "!{bam_sorted}" "!{sample_id}.sorted.bam.bai"
  """

  stub:
  """
  set -euo pipefail
  : > "!{sample_id}.sorted.bam.bai"
  """
}
