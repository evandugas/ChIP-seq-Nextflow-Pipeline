#!/usr/bin/env nextflow

process POS2BED {
  label 'process_low'
  container 'ghcr.io/bf528/homer_samtools:latest'
  publishDir "${params.outdir}/homer/bed", mode: 'copy', overwrite: true

  /*
   * Input: (rep, rep.peaks.txt)
   * Output: (rep, rep.peaks.bed)
   */
  input:
  tuple val(rep), path(homer_txt)

  output:
  tuple val(rep), path("${rep}.peaks.bed"), emit: bed

  shell:
  '''
  set -euo pipefail
  pos2bed.pl "!{homer_txt}" > "!{rep}.peaks.bed"
  '''
}
