#!/usr/bin/env nextflow

process TAGDIR {
  label 'process_low'
  container 'ghcr.io/bf528/homer_samtools:latest'
  publishDir "${params.outdir}/homer/tagdirs", mode: 'copy', overwrite: true

  /*
   * Input: (sample_id, sorted.bam)
   * Output: (sample_id, sample_id_tags/) directory
   */
  input:
  tuple val(sample_id), path(bam_sorted)

  output:
  tuple val(sample_id), path("${sample_id}_tags"), emit: tagdir

  shell:
  '''
  set -euo pipefail
  makeTagDirectory "!{sample_id}_tags" "!{bam_sorted}"
  '''
}
