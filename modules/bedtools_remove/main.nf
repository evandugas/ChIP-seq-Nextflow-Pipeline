#!/usr/bin/env nextflow

process BEDTOOLS_BLACKLIST_FILTER {
  label 'process_short'
  container 'ghcr.io/bf528/bedtools:latest'
  publishDir "${params.outdir}/peaks", mode: 'copy', overwrite: true

  input:
  tuple val(rep), path(peaks_bed)      // e.g., ('rep1', rep1.peaks.bed)
  path blacklist_bed                   // e.g., hg38-blacklist.v2.bed

  output:
  tuple val(rep), path("${rep}.peaks.filtered.bed"), emit: filtered

  when:
  params.blacklist                      // only run if a blacklist path is provided

  /*
    Notes:
    - bedtools intersect -v keeps only A entries with zero overlap to B
    - We sort both inputs to avoid surprises and enable -sorted safely if needed
  */
  script:
  """
  set -euo pipefail

  # sort by coordinate (BED standard)
  sort -k1,1 -k2,2n "${peaks_bed}"     > peaks.sorted.bed
  sort -k1,1 -k2,2n "${blacklist_bed}" > blacklist.sorted.bed

  bedtools intersect -v \
    -a peaks.sorted.bed \
    -b blacklist.sorted.bed \
    > ${rep}.peaks.filtered.bed
  """

  stub:
  """
  touch ${rep}.peaks.filtered.bed
  """
}
