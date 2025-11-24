#!/usr/bin/env nextflow

process FIND_MOTIFS_GENOME {

    label 'process_medium'
    // Use the same container as your other HOMER modules (adjust if different)
    container 'ghcr.io/bf528/homer:latest'
    publishDir "${params.outdir}/motifs", mode: 'copy'

    input:
    // (name, reproducible_peaks.bed)
    tuple val(name), path(peaks_bed)
    // genome FASTA
    path genome_fa

    output:
    // directory with HOMER motif results
    tuple val(name), path("motifs")

    script:
    """
    mkdir -p motifs

    findMotifsGenome.pl \
        ${peaks_bed} \
        ${genome_fa} \
        motifs \
        -size given
    """

    stub:
    """
    mkdir -p motifs
    """
}
