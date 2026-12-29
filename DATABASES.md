# Prepare reference databases

Run the following commands from the MITSscan checkout in one Bash session
after installation. Set DB to a writable directory with space for the
archives, extracted records and indexes. Reuse prepared resources where available.

```bash
export DB="$HOME/databases/mitsscan"
ENV_ROOT="${MITO_ENV_ROOT:-$(conda info --base)/envs}"
mkdir -p "$DB"
```

| Pipeline | Sections | Required resources |
| --- | --- | --- |
| `its` | 1 | SILVA seeds, NCBI rRNA and ITS BLAST databases, taxonomy |
| `mito` | 2–5 | GetOrganelle, MITOS, mitochondrial GenBank references, BOLD COI and taxonomy |
| `both` | 1–5 | Both sets |

## 1. ITSME databases

The installer fetches the setup helper. It runs inside the ITS environment.

```bash
conda run --no-capture-output -p "$ENV_ROOT/itsme" \
  bash "${ITSME_DIR:-../ITSME}/setup_db.sh" --db-dir "$DB/itsme_db" --threads 8
```

The helper downloads the SILVA eukaryotic 18S/28S seed FASTAs, NCBI
`SSU_eukaryote_rRNA`, `ITS_eukaryote_sequences`, `LSU_eukaryote_rRNA`, `taxdb`,
and the NCBI taxonomy dump. It extracts the BLAST databases and taxonomy files.
BLAST+'s `update_blastdb.pl` or `update_blastdb` must be available in this
environment. Use ITSME database helper 1.1.0 or newer: it detects the executable
and supported thread option, omits the unsupported `--blastdb_version` switch,
and tries the public HTTP Galaxy seed endpoint if HTTPS fails. Non-FASTA seed
responses are rejected. Update the ITSME checkout before retrying an older helper.
Existing seed
files are reused unless `--force` is requested; the NCBI downloader checks its
database files for updates.

Expected layout:

```text
$DB/itsme_db/
  silva-euk-18s-id95.fasta
  silva-euk-28s-id98.fasta
  NCBI_rRNA_BLAST/
    SSU_eukaryote_rRNA.*
    ITS_eukaryote_sequences.*
    LSU_eukaryote_rRNA.*
    taxdb.*
  taxdump/
    nodes.dmp
    names.dmp
    merged.dmp
```

No separate manual `makeblastdb` step is needed for these downloaded databases.

Check the BLAST databases before a large batch.

```bash
for name in SSU_eukaryote_rRNA ITS_eukaryote_sequences LSU_eukaryote_rRNA; do
    conda run -p "$ENV_ROOT/itsme" blastdbcmd -db "$DB/itsme_db/NCBI_rRNA_BLAST/$name" -info || break
done
```

ITS-only users can now [run ITSME](docs/usage.md).

## 2. GetOrganelle animal mitochondrial references

```bash
conda run --no-capture-output -p "$ENV_ROOT/getorganelle" get_organelle_config.py --add animal_mt
```

Use the same user account and `GETORG_PATH` during setup and execution.
See [GetOrganelleDB](https://github.com/Kinggerm/GetOrganelleDB) for local initialization.

## 3. MITOS annotation models

Download [refseq89m from Zenodo](https://zenodo.org/records/4284483).
Verify the published checksum before extracting the archive.

```bash
(
  set -e
  mkdir -p "$DB/mitos_data"
  cd "$DB/mitos_data"
  curl -fL --retry 3 https://zenodo.org/records/4284483/files/refseq89m.tar.bz2 -o refseq89m.tar.bz2
  echo 'bb6325e27612e61a6995e88e8ffcecf8  refseq89m.tar.bz2' | md5sum -c -
  tar -xjf refseq89m.tar.bz2
  test -d refseq89m
)
```

Set `--mitos-refdir` to the parent directory `$DB/mitos_data` and
`--mitos-refseqver` to `refseq89m`.

## 4. Annotated mitochondrial references

Use one annotated animal mitochondrial GenBank record per `.gb` file in
`$DB/mitos_genbank`. A curated subset is sufficient. To build a collection
from [NCBI RefSeq](https://ftp.ncbi.nlm.nih.gov/refseq/release/mitochondrion/),
download the genomic flat files, then split the volumes. Use a new directory
for each release. Check the download completed before splitting.

```bash
mkdir -p "$DB/refseq_mito_download"
wget --continue --recursive --level=1 --no-parent --no-directories \
  --accept 'mitochondrion.*.genomic.gbff.gz' \
  --directory-prefix "$DB/refseq_mito_download" \
  https://ftp.ncbi.nlm.nih.gov/refseq/release/mitochondrion/
```

```bash
conda run --no-capture-output -p "$ENV_ROOT/mito_workflow" python - <<'PY'
import gzip
import os
import re
from pathlib import Path
from Bio import SeqIO

source = Path(os.environ['DB'])/'refseq_mito_download'
destination = Path(os.environ['DB'])/'mitos_genbank'
archives = sorted(source.glob('mitochondrion.*.genomic.gbff.gz'))
if not archives:
    raise SystemExit('No genomic GenBank archives found; check the download.')
destination.mkdir(parents=True, exist_ok=True)
written = existing = 0
for archive in archives:
    with gzip.open(archive, 'rt') as handle:
        for record in SeqIO.parse(handle, 'genbank'):
            if not {'Metazoa', 'Animalia'}.intersection(record.annotations.get('taxonomy', [])):
                continue
            if not re.fullmatch(r'[A-Za-z0-9_.-]+', record.id):
                raise ValueError('Unexpected accession: ' + record.id)
            output = destination / (record.id + '.gb')
            if output.exists():
                existing += 1
                continue
            temporary = output.with_suffix('.gb.tmp')
            SeqIO.write(record, temporary, 'genbank')
            temporary.replace(output)
            written += 1
print(f'Prepared {written} animal GenBank records; kept {existing} existing files.')
if not (written or existing):
    raise SystemExit('No animal references found')
PY
```

At first execution, MITSscan creates `tortuga_reference_index.sqlite` automatically
and caches unchanged records. It filters records for animal mitochondrial
annotation, usable CDS/rRNA features, genetic code and configured length bounds;
not every downloaded record will be eligible. Reference names are matched up the
supplied taxonomy hierarchy. No BLAST reference-selection index is needed.

NOVOPlasty receives a derived COX1 seed, MitoFinder the annotated GenBank genome,
mtGrasp its nucleotide sequence, and the gene screen its CDS/rRNA queries.
MITSscan derives these products automatically; you do not need to build separate
mitochondrial protein or nucleotide BLAST databases manually.

## 5. BOLD COI references and taxonomy

Choose a public snapshot from [BOLD data packages](https://boldsystems.org/data/data-packages/).
Download its barcode and taxonomy TSV, completing any required sign-in.
Extract the TSV from the archive or supply a gzip-compressed TSV. The input
needs a process ID, marker, nucleotide sequence and taxonomy columns. Large
snapshots require substantial memory and storage. A regional export should
cover plausible alternative taxa.

Set `BOLD_TSV` to your file and `SOURCE` to the release name, date and URL.

```bash
BOLD_TSV="$HOME/Downloads/barcodes.tsv"
SOURCE="BOLD export $(basename "$BOLD_TSV") from https://boldsystems.org/data/data-packages/"
bash launch_python.sh prepare_bold.py "$BOLD_TSV" --source "$SOURCE" -o "$DB/bold"
```

Use an empty output directory. The helper writes `coi.fasta`, `metadata.tsv`
and `provenance.json`. Use the FASTA and metadata from the same export.
MITSscan builds the BLAST index at runtime. See
`bash launch_python.sh prepare_bold.py --help` for column overrides.

[Run the selected pipeline](docs/usage.md).
