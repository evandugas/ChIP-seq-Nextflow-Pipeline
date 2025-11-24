process MULTIBWSUMMARY {
  label 'process_high'
  container 'ghcr.io/bf528/deeptools:latest'   // pin a version; avoid :latest
  publishDir "${params.outdir}/deeptools", mode: 'copy', overwrite: true

  input:
  // bws is an ORDERED List<Path> from upstream (already sorted)
  tuple val(labels), path(bws)

  output:
  path "multiBigwigSummary.npz",           emit: npz
  path "multiBigwigSummary.rawCounts.tab", emit: raw

  shell:
  '''
  set -euo pipefail
  export MPLCONFIGDIR="$PWD/.mplcache"; mkdir -p "$MPLCONFIGDIR"

  # Sanity: labels/files count must match (evaluated by Nextflow before runtime)
  if [ "!{labels.size()}" -ne "!{bws.size()}" ]; then
    echo "Labels (!{labels.size()}) != files (!{bws.size()})" >&2
    exit 1
  fi

  # Sanitize labels but keep order
  labels_str="!{ labels.collect { it.replaceAll(/[^A-Za-z0-9._-]/,'_') }.join(' ') }"

  echo "multiBigwigSummary on !{bws.size()} bigWigs (ordered):"
  printf '  %s\n' !{ bws.collect { it.getName() }.join(' ') }

  multiBigwigSummary bins \
    --binSize "!{ params.bin_size ?: 500 }" \
    -b !{ bws.collect { it.getName() }.join(' ') } \
    --labels ${labels_str} \
    -o multiBigwigSummary.npz \
    --outRawCounts multiBigwigSummary.rawCounts.tab
  '''
}
