#!/usr/bin/env nextflow

process DEEPTOOLS_BAMCOVERAGE {
  label 'process_low'
  container 'ghcr.io/bf528/deeptools:latest'
  publishDir "${params.outdir}/bigwig", mode: 'copy', overwrite: true

  input:
  tuple val(sample_id), path(bam_sorted), path(bam_bai)

  output:
  tuple val(sample_id), path("${sample_id}.CPM.bw"), emit: bigwig
  
  shell:
  """
  set -euo pipefail
  export MPLCONFIGDIR="\$PWD/.mplcache"   # silence matplotlib cache warnings
  mkdir -p "\$MPLCONFIGDIR"

  # sanity checks
  [[ -s "!{bam_sorted}" ]] || { echo "Missing or empty BAM: !{bam_sorted}" >&2; exit 1; }
  [[ -s "!{bam_bai}"    ]] || { echo "Missing or empty BAI: !{bam_bai}"   >&2; exit 1; }

  bamCoverage -p !{task.cpus} \
              -b "!{bam_sorted}" \
              -o "!{sample_id}.CPM.bw" \
              --normalizeUsing CPM \
              --binSize 25
  """

  stub:
  """
  set -euo pipefail
  : > "!{sample_id}.CPM.bw"
  """
}
