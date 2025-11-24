process SAMTOOLS_FLAGSTAT {
  label 'process_single'
  container 'ghcr.io/bf528/samtools:latest'
  publishDir "${params.outdir}/flagstat", mode: 'copy', overwrite: true

  input:
  tuple val(sample_id), path(bam_sorted)

  output:
  tuple val(sample_id), path("${sample_id}.flagstat.txt"), emit: flagstat


  shell:
  """
  set -euo pipefail
  # sanity: fail if the BAM isn’t present or empty
  [[ -s "!{bam_sorted}" ]] || { echo "Missing BAM: !{bam_sorted}" >&2; exit 1; }
  samtools flagstat "!{bam_sorted}" > "!{sample_id}.flagstat.txt"
  """

  stub:
  """
  set -euo pipefail
  echo "STUB flagstat for !{sample_id}" > "!{sample_id}.flagstat.txt"
  """
}