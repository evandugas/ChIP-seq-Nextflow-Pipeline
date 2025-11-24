#!/usr/bin/env nextflow

process COMPUTEMATRIX {

    label 'process_medium'
    container 'ghcr.io/bf528/deeptools:latest'
    publishDir "${params.outdir}/deeptools", mode: 'copy'

    input:
    // (labels: List<String>, bws: List<Path>, genes_bed: Path)
    tuple val(labels), path(bws), path(genes_bed)

    output:
    // single tuple: (labels, matrix.gz)
    tuple val(labels), path('ip_genes_matrix.gz')

    when:
    bws?.size() > 0

    script:
    def bw_args = bws.collect { it.toString() }.join(' ')

    """
    computeMatrix scale-regions \
        -S ${bw_args} \
        -R ${genes_bed} \
        --beforeRegionStartLength ${params.window} \
        --afterRegionStartLength ${params.window} \
        --regionBodyLength 5000 \
        --skipZeros \
        --missingDataAsZero \
        --binSize ${params.bin_size} \
        -o ip_genes_matrix.gz
    """

    stub:
    """
    touch ip_genes_matrix.gz
    """
}
