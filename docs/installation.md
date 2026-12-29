# Install MITSscan

Use Linux (x86-64), Bash, Git and [Conda](https://docs.conda.io/projects/conda/en/stable/user-guide/install/index.html).
Install curl, wget, tar, gzip, bzip2, awk, grep, sed, findutils and GNU coreutils
(including sort and md5sum). Use a writable project directory and enough space
for reference downloads and temporary assembly files.

## Choose one installation

```bash
git clone https://github.com/Middle-Author-Bioinformatics/MITSscan.git
cd MITSscan
```

| Goal | Run one command | Databases |
| --- | --- | --- |
| ITS only | `bash install.sh --pipeline its --with-envs` | Section 1 |
| Mitochondria only | `bash install.sh --pipeline mito --with-envs` | Sections 2–5 |
| Both | `bash install.sh --pipeline both --with-envs` | Sections 1–5 |

The installer puts the selected source checkouts beside MITSscan. The shared
controller imports MitoMine in all modes. An ITS-only install skips all
mitochondrial environments and databases. A mitochondrial install skips ITSME.
Omit `--with-envs` to fetch only source code and reuse existing software.
Running the installer again with `both` adds the missing components.

## Environment layout

The launcher selects tools with `conda run`. No manual activation or JSON
configuration is needed for the standard install. The default environment
directory is `$(conda info --base)/envs`. For a read-only Conda installation,
set a writable location before installing and keep it set for all runs.

```bash
export MITO_ENV_ROOT="$HOME/.local/share/mitsscan/envs"
```

| Prefix under the environment directory | Dependencies and use |
| --- | --- |
| itsme | Python 3.11, Biopython ≥1.83, Bowtie2 including bowtie2-build, SAMtools ≥1.15, BCFtools, SPAdes, BLAST+ ≥2.14, ITSx, BBMap/BBDuk, Trimmomatic, FLASH2, pigz and SeqKit. Runs the controller for ITS-only installations. |
| mito_workflow | Python 3.11, Biopython ≥1.83, BLAST+ ≥2.14, fastp, minimap2, SPAdes and MEGAHIT |
| mito-novoplasty | NOVOPlasty and Perl |
| getorganelle | GetOrganelle and its read and assembly entry points |
| mito-mitofinder | MitoFinder |
| mito-mtgrasp | mtGrasp |
| mito-mitos2 | MITOS ≥2 |

Conda resolves transitive dependencies, including Java for trimming and HMMER
for ITSx. Packages come from conda-forge and Bioconda, in that order. Review
[install.sh](https://github.com/Middle-Author-Bioinformatics/MITSscan/blob/main/install.sh) for the exact package specifications. Existing
environments are reused without modifying them. If one is incomplete, install
the missing tools in that prefix or choose a fresh environment root.

## Check the installation

```bash
./mitsscan --help
bash launch_python.sh check_tools.py --pipeline both
```

Replace `both` with your selected mode. The checker probes launchers and saves
`tool_checks.json`. Some tools exit nonzero on help. Review those messages.
For ITS, also check the programs inside the ITSME environment.

```bash
ENV_ROOT="${MITO_ENV_ROOT:-$(conda info --base)/envs}"
conda run -p "$ENV_ROOT/itsme" bash -c '
  for tool in bowtie2 bowtie2-build samtools bcftools spades.py blastn blastdbcmd ITSx bbduk.sh trimmomatic flash2 pigz seqkit; do
    command -v "$tool" || exit 1
  done
  command -v update_blastdb.pl || command -v update_blastdb'
```

Next, [prepare the databases](databases.md) and [run an analysis](usage.md).
The installer does not download the reference collections.

## Existing installations

Set `MITO_CONDA_EXE` to your Conda executable if it is outside PATH.
`MITO_PYTHON` overrides the controller Python. Use `ITSME_DIR` and
`MITOMINE_DIR` for custom source directories during installation and execution.
Alternatively pass `--itsme-dir PATH` to setup and `--itsme-script PATH/itsme.v2.sh`
to the controller. A custom `--config` replaces environment discovery.
Use [config.example.json](https://github.com/Middle-Author-Bioinformatics/MITSscan/blob/main/config.example.json) as a template, set the actual
executable paths, and provide every required command that is outside PATH.

To update clean source checkouts, run these commands from MITSscan. Set the
selector to your installed mode. This leaves existing environments and reference
databases in place.

```bash
git pull --ff-only
bash install.sh --pipeline both --update
```
