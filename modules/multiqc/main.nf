#!/usr/bin/env nextflow

process MULTIQC {
  label 'process_single'
  container 'ghcr.io/bf528/multiqc:latest'
  publishDir "${params.outdir}/multiqc", mode: 'copy', overwrite: true

  input:
  // Accept a list of files (Nextflow will stage them here)
  path(mqc_inputs)

  output:
  path("multiqc_report.html"), emit: report
  path("multiqc_data"),        emit: data

  shell:
  """
  set -euo pipefail
  # Run MultiQC in the current directory where inputs are staged
  multiqc -o ./ .
  """

  stub:
  """
  set -euo pipefail
  mkdir -p multiqc_data
  echo "STUB" > multiqc_report.html
  """
}


