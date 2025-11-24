#!/usr/bin/env nextflow

process BOWTIE2_BUILD {
  label 'process_high'
  container 'ghcr.io/bf528/bowtie2:latest'

  // Publish index into refs/, NOT results/
  publishDir "${params.refdir}/bowtie2_index", mode: 'copy'

  input:
  path genome_fa

  output:
  // 1) all index files (for staging into downstream tasks)
  path "bt2_index.*.bt2", emit: idx_files
  // 2) literal prefix used by bowtie2 -x (no extension, no path)
  val("bt2_index"),       emit: prefix

  shell:
  """
  set -euo pipefail
  bowtie2-build -q "!{genome_fa}" bt2_index
  """
}
