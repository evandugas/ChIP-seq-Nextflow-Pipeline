#!/usr/bin/env nextflow

process ANNOTATE {
  label 'process_low'
  container 'ghcr.io/bf528/homer_samtools:latest'
  publishDir "${params.outdir}/peaks/annotation", mode: 'copy', overwrite: true

  input:
  tuple val(name), path(peaks_bed)
  path fasta
  path gtf

  output:
  tuple val(name), path("${name}.annotated.txt"), emit: annotated
  tuple val(name), path("${name}.annStats.txt"),  emit: stats

  script:
  """
  set -euo pipefail

  # Correct usage for custom genome:
  # annotatePeaks.pl <peaks> <fasta> -gtf <gtf> [options]
  annotatePeaks.pl ${peaks_bed} ${fasta} \
      -gtf ${gtf} \
      -cpu ${task.cpus} \
      -annStats ${name}.annStats.txt \
      > ${name}.annotated.txt
  """
}


