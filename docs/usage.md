# Run an analysis

Run the examples in Bash from the MITSscan checkout after
[installation](installation.md) and [database setup](databases.md). Set the
paths to your paired FASTQ directory, output parent and reference directory.

```bash
READS="$HOME/project/raw_reads"
OUT="$HOME/project/results"
DB="$HOME/databases/mitsscan"
mkdir -p "$OUT"
```

Use one pair per sample. For example, `S1_R1_001.fastq.gz` and
`S1_R2_001.fastq.gz` give sample `S1`. The suffixes `_R1.fastq.gz` and
`_1.fq.gz` with matching mates also work. Merge lanes first.

## ITS only

```bash
./mitsscan --pipeline its -i "$READS" -o "$OUT/its" \
  --itsme-db "$DB/itsme_db" --sensitivity 2 -t 8 -m 32
```

No sample sheet or mitochondrial resources are required. The controller uses
the original pairs. Use standalone ITSME for additional unpaired input.

## Set up mitochondrial inputs

For `mito` and `both`, generate the sheet once and edit it before proceeding.
Skip generation if you have a completed TSV.

```bash
SHEET="$HOME/project/samples.tsv"
./mitsscan --pipeline mito -i "$READS" --make-sample-sheet "$SHEET"
```

Fill `target_taxon` with each expected identity. Supply a verified NCBI
mitochondrial translation table in `mt_code` when known. Add available
taxonomy ranks for reference selection. Use absolute paths for optional
`reference_gb` and `seed_fasta` overrides. A missing genetic code can prevent
annotation if the reference cannot supply it. See [reference selection](reference-selection.md).

Set the shared arguments in the same Bash session.

```bash
mito_args=(
  -i "$READS" --samples "$SHEET"
  --genbank-dir "$DB/mitos_genbank"
  --bold-fasta "$DB/bold/coi.fasta" --bold-metadata "$DB/bold/metadata.tsv"
  --mitos-refdir "$DB/mitos_data" --mitos-refseqver refseq89m
  -t 8 -m 32
)
```

## Mitochondria only

```bash
./mitsscan --pipeline mito "${mito_args[@]}" -o "$OUT/mito"
```

## Both pipelines

```bash
./mitsscan --pipeline both "${mito_args[@]}" -o "$OUT/both" --itsme-db "$DB/itsme_db"
```

Combined mode runs ITSME once after read-based mitochondrial recovery and
before any whole-genome fallback. The default mode is `both`.

## Check results

Use `--only-sample S1` for a first trial or `--dry-run` with a fresh output
directory to inspect the plan. Adjust threads and assembler memory (GB) for
your machine. Use separate output directories for each mode. Resume unchanged
runs with `--resume`. Add `--keep-intermediates` before running if you need
intermediate assemblies.

Open `dashboard.html` in the chosen output directory and check
`cohort_summary.csv` for failed stages. ITS candidates appear in
`cohort_ITS.fasta` and `cohort_its_loci.csv`. Review sequence quality, taxonomy
and read support before using a candidate. See [results](results.md).
