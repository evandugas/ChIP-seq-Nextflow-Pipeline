process TRIMMOMATIC {
  label 'process_low'
  container 'ghcr.io/bf528/trimmomatic:latest'
  publishDir "${params.outdir}/trimmed", mode: 'copy', overwrite: true

  input:
  tuple val(sample_id), path(reads)
  path adapter_fa

  output:
  tuple val(sample_id), path("${sample_id}.trimmed.fastq.gz"), emit: trimmed
  path "${sample_id}.trim.log", emit: trimlog

  shell:
  """
  set -euo pipefail

  if command -v trimmomatic >/dev/null 2>&1; then
    trimmomatic SE -threads !{task.cpus} \
      !{reads} !{sample_id}.trimmed.fastq.gz \
      ILLUMINACLIP:!{adapter_fa}:2:30:10 \
      LEADING:3 TRAILING:3 SLIDINGWINDOW:4:15 MINLEN:36 \
      2> !{sample_id}.trim.log
  else
    JAR=""
    for p in /usr/local/share/trimmomatic*/trimmomatic*.jar /usr/local/bin/trimmomatic*.jar /opt/trimmomatic*/trimmomatic*.jar; do
      [ -f "\$p" ] && JAR="\$p" && break
    done
    [ -n "\$JAR" ] || { echo "Trimmomatic not found in container"; exit 127; }
    java -Xmx2g -jar "\$JAR" SE -threads !{task.cpus} \
      !{reads} !{sample_id}.trimmed.fastq.gz \
      ILLUMINACLIP:!{adapter_fa}:2:30:10 \
      LEADING:3 TRAILING:3 SLIDINGWINDOW:4:15 MINLEN:36 \
      2> !{sample_id}.trim.log
  fi
  """
}