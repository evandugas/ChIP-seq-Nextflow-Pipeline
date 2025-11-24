#!/usr/bin/env nextflow

process BEDTOOLS_INTERSECT {
  label 'process_medium'
  container 'ghcr.io/bf528/bedtools:latest'
  publishDir "${params.outdir}/peaks", mode: 'copy', overwrite: true

  input:
  tuple path(bed_a), path(bed_b), val(minfrac), val(do_recip)

  output:
  path "reproducible_peaks.bed", emit: bed


  when:
  bed_a && bed_b

  script:
  def rflag = do_recip ? "-r" : ""
  """
  set -euo pipefail

  # Sort inputs (bedtools requires sorted BED for merge)
  bedtools sort -i ${bed_a} > a.sorted.bed
  bedtools sort -i ${bed_b} > b.sorted.bed

  # Intersect with reciprocal overlap if requested, then merge to de-duplicate
  bedtools intersect -a a.sorted.bed -b b.sorted.bed ${rflag} -f ${minfrac} \
    | bedtools sort -i - \
    | bedtools merge -i - > reproducible_peaks.bed
  """

  stub:
  """
  touch reproducible_peaks.bed
  """
}
