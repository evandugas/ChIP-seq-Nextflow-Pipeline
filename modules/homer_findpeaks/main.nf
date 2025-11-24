#!/usr/bin/env nextflow

process FINDPEAKS {
  label 'process_low'
  container 'ghcr.io/bf528/homer_samtools:latest'
  publishDir "${params.outdir}/homer/peaks", mode: 'copy', overwrite: true

  /*
   * Input: (rep, ip_tagdir, ctrl_tagdir)
   * Output: (rep, rep.peaks.txt)
   */
  input:
  tuple val(rep), path(ip_tagdir), path(ctrl_tagdir)

  output:
  tuple val(rep), path("${rep}.peaks.txt"), emit: peaks

  shell:
  '''
  set -euo pipefail
  # For TF ChIP-seq:
  findPeaks "!{ip_tagdir}" -style factor -i "!{ctrl_tagdir}" > "!{rep}.peaks.txt"
  '''
}
