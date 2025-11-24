process PLOTCORRELATION {
  label 'process_medium'
  container 'ghcr.io/bf528/deeptools:latest'
  publishDir "${params.outdir}/deeptools", mode: 'copy', overwrite: true

  input:
  path 'multiBigwigSummary.npz'
  val labels

  output:
  path 'plotCorrelation.heatmap.png'
  path 'plotCorrelation.corr.txt'

  shell:
  """
  set -euo pipefail
  export MPLCONFIGDIR="\$PWD/.mplcache"; mkdir -p "\$MPLCONFIGDIR"

  labels_str="!{ labels.collect{ it.replaceAll(/[^A-Za-z0-9._-]/,'_') }.join(' ') }"

  python - <<'PY'
import numpy as np, sys
d = np.load('multiBigwigSummary.npz')
M = d['matrix'] if 'matrix' in d.files else None
print("NPZ keys:", d.files)
print("matrix shape:", None if M is None else M.shape)
sys.exit(0 if (M is not None and M.size>0) else 2)
PY

  plotCorrelation \
    --corData "multiBigwigSummary.npz" \
    --whatToPlot heatmap \
    --corMethod spearman \
    --plotFile "plotCorrelation.heatmap.png" \
    --outFileCorMatrix "plotCorrelation.corr.txt" \
    --plotNumbers \
    --labels \${labels_str}
  """
}
