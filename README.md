# MITSscan

Recover nuclear ITS sequences with **ITSME**, mitochondrial genomes with
**MitoMine**, or both from paired FASTQ files. One command runs the selected
analysis and builds a portable HTML dashboard.

## Install

Start with Linux, Bash, Git and Conda. See [all prerequisites and dependencies](docs/installation.md).
Clone just this repository.

```bash
git clone https://github.com/Middle-Author-Bioinformatics/MITSscan.git
cd MITSscan
```

Choose **one** row and run the installation command before preparing the databases.

| Goal | Install software | [Database setup](DATABASES.md) | [Run examples](docs/usage.md) |
| --- | --- | --- | --- |
| ITS | `bash install.sh --pipeline its --with-envs` | Section 1 | [ITS only](docs/usage.md#its-only) |
| Mitochondria | `bash install.sh --pipeline mito --with-envs` | Sections 2–5 | [Mitochondria only](docs/usage.md#set-up-mitochondrial-inputs) |
| Both | `bash install.sh --pipeline both --with-envs` | Sections 1–5 | [Both pipelines](docs/usage.md#set-up-mitochondrial-inputs) |

The installer fetches the source code beside MITSscan. ITS uses shared
controller code from MitoMine, so the ITS installer fetches that code but
skips mitochondrial software and references. The mitochondrial installer
skips ITSME. Existing environments are reused. For source-only setup, omit
`--with-envs`. [Update or customize an installation](docs/installation.md#existing-installations).

## Run

[Prepare references](DATABASES.md) first. For ITS alone, set the read and
database paths and run from MITSscan.

```bash
./mitsscan --pipeline its -i "$HOME/project/raw_reads" -o "$HOME/project/results/its" \
  --itsme-db "$HOME/databases/mitsscan/itsme_db" -t 8 -m 32
```

For mitochondrial or combined runs, [generate a sample sheet and set the
reference paths](docs/usage.md#set-up-mitochondrial-inputs). Use
`--pipeline mito` or `--pipeline both`. Run `./mitsscan --help` for all options.

## Review results

Open `dashboard.html` in the output folder. Check `cohort_summary.csv` for
each sample's status. A successful run can yield zero complete sequences.
Keep the full output directory together so downloads continue to work.

- [Results and files](docs/results.md) · [Dashboard](DASHBOARD.md) · [Assembly evidence](ASSEMBLY_EVIDENCE.md)
- [Controller options](CONTROLLER.md) · [Reference selection](REFERENCE_SELECTION.md)
- [Refresh or reannotate a run](docs/operations.md) · [Troubleshooting](docs/troubleshooting.md)
- [Validation](VALIDATION.md) · [Release history](CHANGELOG.md)

## Export ITS candidates

Run this after updating MITSscan to refresh an inactive cohort without rerunning
assembly. Use the same command for older outputs. Keep the complete run directory.

```bash
bash refresh_reports.sh /path/to/run
```

The dashboard counts ambiguous bases in the selected mitochondrial assembly
and each distinct ITS1–5.8S–ITS2 sequence. The total includes Ns and other
non-ACGT symbols, counted separately and ignoring case. N positions are
1-based and inclusive within the selected sequence. Expand the full rDNA
locus to check the representative including its flanks. A dash means that
the sequence is unavailable. Zero means the sequence was checked.

`cohort_its_loci.csv` includes `its_ambiguous_bp`, `its_n_bp`,
`its_other_ambiguous_bp` and `its_longest_n_run_bp`. To update saved
reports using retained FASTAs, run `bash refresh_reports.sh RUN_DIR`.

* cohort_ITS.fasta contains distinct complete ITS candidates from successful runs.
  IDs combine sample and representative. Multiple taxa can occur in one library.
* Each sample's ITSME/unique_ITS.fasta and ITSME/ITS_sources.tsv connect
  representatives to the original contigs, paths, node order and taxonomies.
* The dashboard and cohort_its_loci.csv count identical oriented ITS cassettes
  once within each library. The member_count column counts the original records.
  Missing sequence data stays separate. Near matches are never collapsed.
* Report refresh preserves existing native files. Previously discarded evidence
  cannot be reconstructed. New compact runs retain graph validation files and
  source paths, including alternative reconstructions with identical ITS.

Before GenBank submission, select the correct specimen sequence, review ambiguous
calls, confirm specimen metadata and inspect the portal's ITSx annotation.
The cohort FASTA includes all taxa and is intended for review.

## References and sample identities

Reference-dependent tools need a suitable mitochondrial reference; GetOrganelle
can bootstrap from its installed database without a custom reference. Target
validation still needs the intended sample identity, which cannot be inferred
from a sample ID such as W30877.
Create your sample sheet once:

```bash
./mitsscan --pipeline mito "$HOME/project/raw_reads" \
    --make-sample-sheet samples.tsv
```

Fill the tab-separated columns:

| Column | Meaning |
| --- | --- |
| `sample` | FASTQ stem, e.g. `W30877`. |
| `target_taxon` | Expected species or other chosen rank, spelled as in BOLD metadata. Confirmation is only at this requested taxon, not automatically at species level. |
| `mt_code` | Optional explicit NCBI mitochondrial translation table. Inferred only when eligible references at the closest matching rank agree on a code. Without a reference it remains unknown and annotation requires an explicit override. |
| `reference_gb` | Optional path override for ONE annotated mitochondrial genome. Blank/missing uses local hierarchical taxonomy matching by default. Relative override paths are resolved against the sheet directory. |
| `seed_fasta` | Optional mitochondrial/COI nucleotide seed. If blank, the controller derives COX1 from `reference_gb`. |
| `kingdom`, `phylum`, `class`, `order`, `family`, `genus`, `species` | Recommended full input hierarchy. Rank column names may be lower or title case. `species` may contain the epithet or full binomial. Missing ranks remain blank. |

The reference must have uniquely named CDS/rRNA genes, including COX1,
at least three CDS genes and at least one rRNA. The expected CDS/rRNA gene set is
derived from that reference; it does not assume every animal has exactly 13 CDS
genes. An unrepresentative or incomplete reference weakens this screen. Repeated
gene names, ambiguous reference gene DNA or multiple GenBank records are rejected
for explicit curation. Before/after (`<`/`>`) annotation boundaries are allowed as
homology queries when the extracted DNA is unambiguous; uncertain CDS boundaries
also require an explicit GenBank protein translation. They are reported in
`references/reference_quality.json` and the final summary, and cannot establish
full-length gene boundaries. Other uncertain coordinate types remain rejected.
rRNA product labels `s-rRNA`/`l-rRNA`, 12S/16S and small/large subunit labels are
recognized when `/gene` is absent. This version does not model duplicated genes
or multipartite mitochondrial genomes. Single-contig linear/unclosed candidates
are annotated by default; accepting them requires `--accept-topology any`. This is not validation
of telomeres or biological terminal structures.

An unavailable initial local reference now triggers custom-reference-free
mitochondrial recovery in the same sample tree. In combined mode ITSME still
runs; WGS remains available. Initial selection diagnostics are retained in
reference_failures.tsv. See REFERENCE_SELECTION.md for bootstrap assessment
when no gene annotation reference is available.

From GenBank the controller derives: a mitochondrial FASTA for mtGrasp, COX1 seed,
CDS translations for completeness screening, and CDS/rRNA nucleotide labels for
GetOrganelle assembly extraction. No rDNA database from ITSME substitutes for
these mitochondrial references.

## BOLD validation

Use a local BOLD COI reference export, with taxonomic metadata and provenance. The
controller does not upload sample data to BOLD and does not call an undocumented
online identification API. This is a BLAST comparison against BOLD-derived records,
not the hosted BOLD identification engine.

Download the sequence-and-taxonomy TSV from the official BOLD data packages page,
then normalize its COI records. See [DATABASES.md](DATABASES.md#5-bold-coi-references-and-taxonomy)
for the required download format and preparation steps.

```bash
bash launch_python.sh prepare_bold.py /path/to/bold_export.tsv.gz \
    --source 'BOLD dataset URL/version; downloaded YYYY-MM-DD' \
    -o /path/to/bold_coi
```

The helper recognizes `nuc`/`nucleotides`/`nucleotide_sequence`/`sequence`,
`processid`/`process_id`, and `marker_code`/`marker`/`markercode`. Explicit column
overrides are available in `--help`. Taxonomy comes from standard kingdom through
subspecies columns. It retains eligible COI/COI-5P records of at least 150 bp by default and
logs skipped records. It does not download the reference dataset.

Alternatively supply an existing FASTA and a normalized metadata TSV with exactly
matching FASTA identifiers and these fields:

`sequence_id`, `processid`, `taxon`, `lineage`, `source`.

Lineage is semicolon-separated, with full taxon names. `source` should identify
the BOLD dataset/release and retrieval date. `examples/bold_metadata.tsv` is a
format example containing fictional placeholder data, not a reference database.

Include plausible alternative taxa and contaminants. A target-only reference set
cannot exclude other organisms that are absent from that set. References can be
incomplete, mislabeled or unable to separate species; matching COI does not verify
every other base in the assembled contig or exclude NUMTs/mitochondrial chimeras.

COX1 is located by translated comparison to the curated reference. Its nucleotide
sequence is searched against the BOLD COI database. Defaults require >=97%
identity, >=150 aligned bp and >=80% of the shorter marker/barcode sequence.
Every qualifying hit within 2% of the best bit score must agree with the requested
taxon. Missing metadata, conflicting near-best hits, a higher-scoring hit failing
quality gates leaves the candidate unresolved. Reaching the subject limit alone
no longer rejects the candidate: a score boundary below the near-best window
allows the returned near-best evidence to be evaluated. If the window is still
truncated, the search expands tenfold from `--bold-max-hits` (default 500) up to
`--bold-search-max-hits` (default 50,000). A tied/truncated window at the hard cap
remains unresolved. Search limits, boundary scores and attempts are saved in
`bold_evidence.json`; taxonomic conflicts and missing metadata still block confirmation.

These are configurable starting heuristics, not calibrated species boundaries.
Per-candidate raw hits and BOLD process IDs, taxonomy, source and decision reason
are retained. Species-level expectations without an adequate BOLD match remain
unresolved; broaden `target_taxon` only when that is scientifically appropriate.

## Runtime and restart controls

| Option | Default / effect |
| --- | --- |
| `--method-timeout` | 60 minutes per NOVOPlasty/GetOrganelle/MitoFinder/mtGrasp call. |
| `--assembly-timeout` | 0 (unlimited) for the WGS assembler; set a positive number of minutes to impose a deadline. |
| `--annotation-timeout` | 120 minutes for MITOS2. |
| `--validation-timeout` | 20 minutes per BLAST or junction-read verification call. |
| `--itsme-timeout` | 180 minutes for the ITSME process group in full mode. |
| `--assembly-percent` | 100. Change to e.g. `10` for WGS read subsetting only. |
| `--sampling-seed` | 17. Reproducible Bernoulli template sampling; actual percentage may differ slightly. |
| `--assembler` | `metaspades`; `megahit` is supported as an alternative. |
| `--skip-method` | Repeat to disable individual recovery tools explicitly. |
| `--resume` / `--skip-existing` | Reuse finalized compact samples; with `--keep-intermediates`, reuse successful matching stages. |
| `--keep-intermediates` | Preserve full stage work for debugging/retries; default exports essentials and deletes scratch files. |
| `--only-sample` | Run one sample from the sheet, preserving other saved cohort entries. |
| `--dry-run` | Show planned command arrays without launching external tools. |
| `--env-root` | `$(conda info --base)/envs`; select existing environments automatically under this root. |
| `--conda` | Optional Conda executable override; the matching Miniconda executable is preferred. |

Timeouts are per invocation, not a guaranteed total run ceiling. Child processes in
the owned process group receive TERM and then KILL if needed. Native process
groups are supported; remotely managed/container-daemon jobs are not guaranteed
to follow the same cleanup behavior. Input scans, Python validation/subsetting,
and reference preparation are not whole-run time limited. NOVOPlasty has no
general thread-count flag; `-t` is passed only to tools that support it.

`-m` is provided to NOVOPlasty, MitoFinder and WGS assemblers, not enforced as a
global memory limit for every child process. Fastp uses at most 16 threads.
These controls are starting settings for benchmarking, not optimized parameters.

Successful checkpoints store commands and input fingerprints. Failed tool
directories can be retained with `--keep-intermediates` and retried in new `attempt_NNN` directories. Changing
reference content, biological options, input FASTQ stamps, or command configuration
requires a new output directory. Ordinary `--resume` can be used for an interrupted
run with unchanged settings. Completed compact samples are reused as a whole;
removed intermediates cannot be resumed. Retry finalized analyses in a new root. Interrupted stages are rerun, not resumed internally.
Do not run two controllers into the same output directory: an advisory lock blocks
concurrent writers. Use separate output directories for independent jobs.

Dry runs require a new/empty output directory and create a plan/checkpoint tree with hypothetical outputs and no biological
assessment. Use a separate dry-run output directory, or `--resume` when subsequently
executing that same plan. Decisions dependent on recovery cannot be predicted by
the dry run, so the plan shows the methods that could be needed.

## Circularity, completeness, rescue and fallback output

Circularity is accepted from a GetOrganelle closed graph output, a NOVOPlasty
`Circularized_assembly` output, or mtGrasp's explicit circular FASTA label.
An `incomplete` path filename never establishes circularity. MitoFinder's
single-contig circularization log is usable only with additional raw-read junction
support. Exact terminal repeats alone also require that support: at least three
distinct templates with MAPQ >=20, a continuous alignment >=20 bp on both sides
of the join, and at least two alignment start/strand combinations. Alignments
compete against the full candidate to reduce internal-repeat artifacts.

The reference gene screen requires every expected CDS and rRNA to have >=80%
single-HSP query coverage, at >=30% amino-acid identity / >=70% rRNA nucleotide
identity. Established circular candidates are doubled to handle origin-spanning
genes. Unclosed candidates are screened once with their sequence ends preserved.
The default requires all reference genes and 10-30 kb length; optional gene-count,
length, OR and AND rules are described in `CONTROLLER.md`. Every policy still
requires target confirmation and zero ambiguous bases. All these
thresholds are adjustable. This is evidence for reference gene recovery, not a
proof of full tRNA content, intact reading frames, or perfect assembly. MITOS2
annotation is retained for gene-boundary/tRNA review; its success is separate from
the recovery gate and is not claimed to independently confirm every gene.

Only noncircular candidates with `confirmed_target` COI status are eligible as
sample-specific rescue seeds. The strongest eligible partial can seed subsequent
GetOrganelle-from-reads/mtGrasp attempts. GetOrganelle's assembly mode has no
`-s` read-seed argument; verified partial sequence is appended to its nucleotide
label set instead. MitoFinder uses the annotated GenBank reference, not an
unsupported seed flag. Every rescue source is recorded in `rescue_seed.json`.

When no candidate passes, the best single contiguous candidate is still exported.
Confirmed-target sequences rank ahead of unresolved/non-target candidates; gene
recovery, ambiguity and length break ties. Contigs are not concatenated across
gaps to imitate completeness. If no candidate sequence exists, no FASTA is
fabricated. Unresolved, non-target and partial candidates retain their true status.

## Outputs

| Path | Contents |
| --- | --- |
| `cohort_summary.csv` | One row per sample: mitochondrial recovery and execution flags, plus reported ITSME locus counts, ITS/locus lengths and consensus taxa/ranks. |
| `cohort_its_loci.csv` | One row per reported complete ITSME locus: ITS cassette/region lengths, full locus length and consensus taxonomy. |
| `environment_selection.tsv`, `.json` | Selected stage environments and other matching installations; generated automatically when no explicit config is supplied. |
| `cohort_gene_recovery.csv` | Per-gene reference coverage and identity for each sample's selected candidate. |
| `SAMPLE/*/best_sequence.fasta` | Best single contiguous candidate, potentially partial or unresolved; always read its summary. |
| `recovery_policy.json` | Active recovery mode, linear ranking, WGS deadline and assembly-disable setting. |
| `acceptance_policy.json` | Strict acceptance checks and thresholds; these gate stopping only in explicit legacy acceptance mode. |
| `SAMPLE/*/accepted_candidate.fasta` | Candidate that met the selected stopping policy; may be incomplete or unclosed under relaxed settings. |
| `SAMPLE/*/circular_target_candidate.fasta` | Written only for candidates passing circularity, reference gene recovery and COI target checks. |
| `SAMPLE/final/summary.json` | Selection, evidence, statuses and caveats. |
| `SAMPLE/*/annotation_summary.json` | MITOS2 GFF feature counts and reported gene labels. |
| `SAMPLE/final/gene_recovery.csv` | CDS/rRNA homology recovery against the curated reference; CDS lengths are amino acids, rRNA lengths are nucleotides. |
| `SAMPLE/candidates.tsv` | All assessed candidate paths, gene recovery and taxonomic/circularity decisions. |
| `SAMPLE/candidates/*/bold_hits.tsv` | Raw COI BLAST alignments. |
| `SAMPLE/candidates/*/bold_evidence.json` | BOLD process IDs, taxa, provenance and decision reason. |
| `SAMPLE/candidates/*/assessment.json` | Per-candidate reference-gene, ambiguity and circularity evidence. |
| `SAMPLE/stages.tsv`, `stages.json` | Every attempted, cached, skipped, failed or timed-out stage. |
| `SAMPLE/logs/` | Exact commands and native program output. |
| `SAMPLE/*/wgs_sampling.json` | Requested and actual assembly subset sizes, if sampling was enabled. |
| `SAMPLE/*/mitos_*` | MITOS2 final annotation/sequence files and a GFF-derived feature TSV. |
| `SAMPLE/ITSME/*` | ITSME final FASTAs, tables and graphs, in standalone or combined mode. |
| `SAMPLE/final/outputs_manifest.tsv` | Retained output inventory and original source paths. |
| `SAMPLE/cleanup.json`, `cleanup_removed.tsv` | Compaction statistics and removed intermediate paths. |

Default circle-first runs use `circular_recovered_annotated` or
`linear_recovered_annotated`; the corresponding `annotation_failed`,
`annotation_unavailable` and `annotation_disabled` suffixes record annotation
outcomes. These names describe the selected topology and do not assert target
identity. `recovery_policy.json` and per-sample summaries record how selection
was made. In legacy acceptance mode, `recovered_annotated` means the defined recovery gates passed and a nonempty MITOS2
GFF was produced. `recovered_annotation_failed` means recovery passed but annotation
failed. Relaxed-policy winners use `accepted_by_policy_annotated` or
`accepted_by_policy_annotation_failed`; those names do not claim complete or
circular mitogenomes. Other statuses include `partial_target_confirmed`, `unresolved_candidate`,
`no_candidate` and `failed`. A failed requested WGS/ITSME execution stage or attempted annotation produces
a nonzero batch exit status while subsequent samples continue. Recovery-method
failures followed by successful fallback remain visible without invalidating that
successful recovery. Compaction preserves these statuses and logs even when
failed-stage scratch is removed. Without a recovery winner, method/validation failures produce
a nonzero exit status. Biological non-recovery with successfully executed tools
is distinguished from tool execution failure.

## Testing and practical limits

Run the bundled tests with `python -m pytest -q tests` (install pytest separately).
They exercise the controller using synthetic data and CLI doubles: method ordering,
early stopping, annotation timing, WGS fallbacks, target conflicts, safe seed reuse,
resume rules, paired subsampling, junction checks, no-assembly mode and child-process
timeouts. They do not benchmark real assembler recovery or validate tool/database
compatibility in your environment. Start with one sample (`--only-sample W30877`) and inspect
native logs and biological outputs before the complete batch.

## Primary documentation used for tool interfaces

- NOVOPlasty and its config format: https://github.com/ndierckx/NOVOPlasty
- GetOrganelle and assembly graph input: https://github.com/Kinggerm/GetOrganelle
- MitoFinder: https://github.com/RemiAllio/MitoFinder
- mtGrasp: https://github.com/BirolLab/mtGrasp
- MITOS2: https://gitlab.com/Bernt/MITOS/-/tree/mitos2
- BOLD exports/API documentation: https://boldsystems.org/data/api/
- BOLD reference packages: https://boldsystems.org/data/data-packages/
- Minimap2: https://github.com/lh3/minimap2

The repository includes the controller. Use the installer for third-party tools,
prepare references separately, and supply your own sample metadata.
