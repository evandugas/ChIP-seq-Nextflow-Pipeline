process FASTQC {
  label 'process_low'
  container 'ghcr.io/bf528/fastqc:latest'
  publishDir "${params.outdir}/fastqc", mode: 'copy', overwrite: true

  input:
  tuple val(sample_id), path(reads)

  output:
  // Emit standardized names so MultiQC can pick them up
  tuple val(sample_id),
        path("${sample_id}_fastqc.zip"),
        path("${sample_id}_fastqc.html")

  shell:
  """
  set -euo pipefail

  fastqc -t !{task.cpus} -o ./ !{reads}

  # FastQC writes <stem>_fastqc.zip/html based on the input file name.
  base=\$(basename !{reads})
  stem="\$base"
  stem="\${stem%.fastq.gz}"
  stem="\${stem%.fq.gz}"
  stem="\${stem%.fastq}"
  stem="\${stem%.fq}"

  # Only rename if the generated names differ from the desired ones
  if [ "\${stem}_fastqc.zip" != "!{sample_id}_fastqc.zip" ]; then
    mv "\${stem}_fastqc.zip"  "!{sample_id}_fastqc.zip"
  fi

  if [ "\${stem}_fastqc.html" != "!{sample_id}_fastqc.html" ]; then
    mv "\${stem}_fastqc.html" "!{sample_id}_fastqc.html"
  fi
  """

  stub:
  """
  : > "!{sample_id}_fastqc.zip"
  : > "!{sample_id}_fastqc.html"
  """
}
