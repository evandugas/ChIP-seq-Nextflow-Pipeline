#!/usr/bin/env nextflow
nextflow.enable.dsl=2

//Modules
include { FASTQC }                 from './modules/fastqc'
include { TRIMMOMATIC }            from './modules/trimmomatic'
include { BOWTIE2_BUILD }          from './modules/bowtie2_build'
include { BOWTIE2_ALIGN }          from './modules/bowtie2_align'
include { SAMTOOLS_SORT }          from './modules/samtools_sort'
include { SAMTOOLS_INDEX }         from './modules/samtools_idx'
include { SAMTOOLS_FLAGSTAT }      from './modules/samtools_flagstat'
include { DEEPTOOLS_BAMCOVERAGE }  from './modules/deeptools_bamcoverage'
include { MULTIQC }                from './modules/multiqc'
include { MULTIBWSUMMARY }         from './modules/deeptools_multibwsummary'
include { PLOTCORRELATION }        from './modules/deeptools_plotcorrelation'
include { TAGDIR }                 from './modules/homer_maketagdir'
include { FINDPEAKS }              from './modules/homer_findpeaks'
include { POS2BED }                from './modules/homer_pos2bed'
include { BEDTOOLS_INTERSECT }     from './modules/bedtools_intersect'
include { BEDTOOLS_BLACKLIST_FILTER } from './modules/bedtools_remove'
include { ANNOTATE }              from './modules/homer_annotatepeaks'
include { COMPUTEMATRIX } from './modules/deeptools_computematrix'
include { PLOTPROFILE   } from './modules/deeptools_plotprofile'
include { FIND_MOTIFS_GENOME } from './modules/homer_findmotifsgenome'


workflow {

  //Choose samplesheet 
  def sheet = params.use_subsampled ? params.subsampled_samplesheet : params.samplesheet
  println ">> Using samplesheet: ${sheet}"

  //Inputs: (sample_id, fastq)
  READS_CH = Channel
    .fromPath(sheet)
    .splitCsv(header: true)
    .map { row -> tuple(row.name as String, file(row.path)) }

  //Build Bowtie2 index
  GENOME_CH = Channel.fromPath(params.genome)
  BOWTIE2_BUILD(GENOME_CH)
  IDX_LIST_CH    = BOWTIE2_BUILD.out.idx_files.toList()
  PREFIX_BASE_CH = BOWTIE2_BUILD.out.prefix.map { p -> new File(p as String).getName() }

  //QC + trimming
  FASTQC(READS_CH)
  ADAPTER_CH = Channel.value( file(params.adapter_fa) )
  TRIMMOMATIC(READS_CH, ADAPTER_CH)
  TRIMMED_CH = TRIMMOMATIC.out.trimmed                          // (sample_id, trimmed.fastq)

  //Align
  ALIGN_IN = TRIMMED_CH.combine(IDX_LIST_CH).combine(PREFIX_BASE_CH) // (id, fastq, [*.bt2], "bt2_index")
  BOWTIE2_ALIGN(ALIGN_IN)
  ALIGNED_CH = BOWTIE2_ALIGN.out.bam                            // (sample_id, sample.unsorted.bam)

  //Sort and Index
  SAMTOOLS_SORT(ALIGNED_CH)
  SORTED_CH = SAMTOOLS_SORT.out.sorted                          // (sample_id, sample.sorted.bam)

  SAMTOOLS_INDEX(SORTED_CH)
  BAI_CH = SAMTOOLS_INDEX.out.bai                               // (sample_id, sample.sorted.bam.bai)

  //BigWig Coverage
  BAMCOV_IN = SORTED_CH.join(BAI_CH, by: 0)                     // (sample_id, bam, bai)
  DEEPTOOLS_BAMCOVERAGE(BAMCOV_IN)
  BIGWIG_CH = DEEPTOOLS_BAMCOVERAGE.out.bigwig                  // (sample_id, sample.CPM.bw)

  BIGWIG_CH.view { t ->
  def sid = t[0]
  def bw  = (t[1] as java.nio.file.Path).toAbsolutePath().normalize()
  "BIGWIG_CH: ${sid}\t${bw}"
 }

  //Flagstat
  SAMTOOLS_FLAGSTAT(SORTED_CH)
  FLAGSTAT_CH = SAMTOOLS_FLAGSTAT.out.flagstat                  // (sample_id, sample.flagstat.txt)

  //MultiQC
  MQC_INPUTS = Channel.empty()
    .mix(FASTQC.out.map { it[1] })      // fastqc .zip
    .mix(FASTQC.out.map { it[2] })      // fastqc .html
    .mix(TRIMMOMATIC.out.trimlog)       // trimmomatic logs
    .mix(BOWTIE2_ALIGN.out.bt2log)      // bowtie2 logs
    .mix(FLAGSTAT_CH.map { it[1] })     // flagstat .txt
  MULTIQC(MQC_INPUTS.collect())


//multiBigWigSummary
BW_INPUT = BIGWIG_CH
  .map { sid, bw -> tuple(sid.toString(), bw) }      // (label, Path)
  .toList()
  .map { items ->
    def sorted = items.sort { a, b -> 
      a[1].fileName.toString() <=> b[1].fileName.toString()
    }
    def labels = sorted.collect { it[0] }
    def paths  = sorted.collect { it[1] }            // List<Path>
    tuple(labels, paths)                             // (List<String>, List<Path>)
  }

//peek
BW_INPUT.view { t -> "BW_INPUT labels=${t[0]} files=${t[1].collect{ it.fileName.toString() }}" }

MULTIBWSUMMARY(BW_INPUT)
NPZ_CH  = MULTIBWSUMMARY.out.npz
RAW_CH  = MULTIBWSUMMARY.out.raw

//PlotCorrelation
LABELS_CH = BW_INPUT.map { it[0] }
PLOTCORRELATION(NPZ_CH, LABELS_CH)


  //TagDir
  TAGDIR_INPUT = SORTED_CH.map { sid, bam_sorted -> tuple(sid, bam_sorted) }
  TAGDIR(TAGDIR_INPUT)
  TAGDIRS = TAGDIR.out.tagdir                                  // (sample_id, sample_id_tags/)

  
  def repOf = { s -> (s =~ /(rep\d+)/).with { it ? it[0] : 'rep_unknown' } }

  IPS = TAGDIRS
    .filter { sid, _ -> sid.toString().startsWith('IP_') }
    .map    { sid, td -> tuple(repOf(sid.toString()), td) }    // (rep, ip_tagdir)

  CTRLS = TAGDIRS
    .filter { sid, _ -> sid.toString().startsWith('INPUT_') }
    .map    { sid, td -> tuple(repOf(sid.toString()), td) }    // (rep, ctrl_tagdir)

  PEAK_IN = IPS.join(CTRLS, by: 0)
    .map { key, ip_td, ctrl_td ->
      def rep = (key instanceof List) ? key[0] : key
      tuple(rep as String, ip_td, ctrl_td)                     // (rep, ip_tagdir, ctrl_tagdir)
    }

  //findPeaks and Pos2bed
  FINDPEAKS(PEAK_IN)
  PEAKS_TXT = FINDPEAKS.out.peaks                               // (rep, rep.peaks.txt)
  POS2BED(PEAKS_TXT)
  PEAKS_BED = POS2BED.out.bed                                   // (rep, rep.peaks.bed)

//Blacklist
//Make the blacklist available as a channel
BLACKLIST_CH = Channel.value( file(params.blacklist) )

//Filter out blacklisted regions per replicate
BEDTOOLS_BLACKLIST_FILTER( PEAKS_BED, BLACKLIST_CH )
FILTERED_PEAKS = BEDTOOLS_BLACKLIST_FILTER.out.filtered     // (rep, rep.peaks.filtered.bed)

//Use filtered replicate BEDs downstream instead of raw PEAKS_BED
REP1_BED = FILTERED_PEAKS.filter { rep, _ -> rep.toString() == 'rep1' }.map { _, bed -> bed }
REP2_BED = FILTERED_PEAKS.filter { rep, _ -> rep.toString() == 'rep2' }.map { _, bed -> bed }

//Fail early if a replicate is missing
REP1_BED.ifEmpty { error "No peaks BED found for rep1" }
REP2_BED.ifEmpty { error "No peaks BED found for rep2" }

//Pair the two replicate BEDs and pass parameters
INTERSECT_IN = REP1_BED.combine(REP2_BED)
  .map { bed1, bed2 -> tuple(bed1, bed2, params.overlap_frac as float, params.reciprocal as boolean) }

BEDTOOLS_INTERSECT(INTERSECT_IN)

FA_CH  = Channel.value( file(params.genome) )
GTF_CH = Channel.value( file(params.gtf) )

REPRO_BED_CH = BEDTOOLS_INTERSECT.out.bed.map { bed -> tuple('reproducible_peaks', bed) }

ANNOTATE(REPRO_BED_CH, FA_CH, GTF_CH)

ANNOTATE.out.annotated.view { t -> "ANNOTATED: ${t[0]} -> ${t[1]}" }
ANNOTATE.out.stats.view { t -> "ANNSTATS: ${t[0]} -> ${t[1]}" }

//compute matrix
  IP_BIGWIGS = BIGWIG_CH
    .filter { sid, _ -> sid.toString().startsWith('IP_') }
    .map    { sid, bw -> tuple(sid.toString(), bw) }

  IP_BW_INPUT = IP_BIGWIGS
    .toList()
    .map { items ->
      if (!items) error "No IP bigWigs found (sample IDs starting with 'IP_')"
      def sorted = items.sort { a, b -> a[0] <=> b[0] }
      def labels = sorted.collect { it[0] }
      def paths  = sorted.collect { it[1] }
      tuple(labels, paths, file(params.ucsc_genes))
    }

  IP_BW_INPUT.view { t ->
    def labels = t[0]
    def files  = t[1].collect { it.fileName.toString() }
    "IP_BW_INPUT labels=${labels} files=${files}"
  }

  COMPUTEMATRIX(IP_BW_INPUT)
  IP_MATRIX_CH = COMPUTEMATRIX.out      // (labels, matrix.gz)

  //Plot profile using matrix
  PLOTPROFILE(IP_MATRIX_CH)

  //HOMER motif enrichment 
  FIND_MOTIFS_GENOME(REPRO_BED_CH, FA_CH)

  FIND_MOTIFS_GENOME.out.view { name, dir ->
    "MOTIFS: ${name} -> ${dir}"
  }

}
