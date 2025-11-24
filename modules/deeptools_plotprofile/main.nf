#!/usr/bin/env nextflow

process PLOTPROFILE {

    label 'process_low'
    container 'ghcr.io/bf528/deeptools:latest'
    publishDir "${params.outdir}/deeptools", mode: 'copy'

    input:
    // (labels, matrix.gz) coming from COMPUTEMATRIX
    tuple val(labels), path(matrix)

    output:
    path "ip_gene_body_profile.${params.plotformat}"

    script:
    def label_str = labels.collect { it.toString() }.join(' ')

    """
    plotProfile \
        -m ${matrix} \
        -out ip_gene_body_profile.${params.plotformat} \
        --perGroup \
        --samplesLabel ${label_str} \
        --regionsLabel Genes \
        --plotTitle "IP ChIP signal over gene bodies (hg38)" \
        --refPointLabel "TSS" \
        --legendLocation upper-right
    """

    stub:
    """
    touch ip_gene_body_profile.${params.plotformat}
    """
}
