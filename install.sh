#!/usr/bin/env bash
# Source-only by default. Conda installations require an explicit opt-in.
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
parent="$(dirname -- "$here")"
its_dir="${ITSME_DIR:-$parent/ITSME}"
mito_dir="${MITOMINE_DIR:-$parent/MitoMine}"
its_url="https://github.com/Middle-Author-Bioinformatics/ITSME.git"
mito_url="${MITOMINE_URL:-https://github.com/Middle-Author-Bioinformatics/MitoMine.git}"
pipeline=both
envs=false
update_its=false
update_mito=false
die() { echo "ERROR: $*" >&2; exit 1; }
while (($#)); do
    case "$1" in
        --pipeline|--itsme-dir|--itsme-url)
            [[ $# -ge 2 && -n "$2" ]] || die "$1 needs a value"
            case "$1" in
                --pipeline) pipeline="$2" ;;
                --itsme-dir) its_dir="$2" ;;
                --itsme-url) its_url="$2" ;;
            esac
            shift 2 ;;
        --with-envs) envs=true; shift ;;
        --update-itsme) update_its=true; shift ;;
        --update) update_its=true; update_mito=true; shift ;;
        -h|--help)
            cat <<'HELP'
Usage: bash install.sh [--pipeline its|mito|both] [--with-envs] [--update]
Fetch selected sources (default both). All modes use the MitoMine runtime.
--with-envs creates missing Conda environments. Existing environments are reused.
--update fast-forwards selected checkouts. --update-itsme updates ITSME only.
--itsme-dir PATH and --itsme-url URL override the ITSME checkout or remote.
See DATABASES.md for reference setup.
HELP
            exit 0 ;;
        *) die "Unknown option: $1" ;;
    esac
done
case "$pipeline" in its|mito|both) ;; *) die "Choose --pipeline its, mito or both" ;; esac
command -v git >/dev/null || die "git is required"
if "$envs"; then
    conda_bin="${MITO_CONDA_EXE:-${CONDA_EXE:-$(type -P conda || true)}}"
    [[ -x "$conda_bin" ]] || die "Install Conda first or set MITO_CONDA_EXE"
    base="$("$conda_bin" info --base)"
    [[ -n "$base" ]] || die "Cannot locate Conda"
    root="${MITO_ENV_ROOT:-$base/envs}"
    [[ "$root" = /* ]] || die "Use an absolute MITO_ENV_ROOT"
fi

checkout() {
    local name="$1" dir="$2" url="$3" entry="$4" update="$5"
    if [[ -f "$dir/$entry" ]]; then
        if "$update"; then
            [[ -e "$dir/.git" ]] || die "$dir is not a Git checkout"
            [[ -z "$(git -C "$dir" status --porcelain --untracked-files=no)" ]] || die "$name has local changes"
            git -C "$dir" pull --ff-only
        else
            echo "Reusing $name: $dir"
        fi
    elif [[ -e "$dir" || -L "$dir" ]]; then
        die "Unexpected destination $dir; nothing overwritten"
    else
        git clone -- "$url" "$dir"
    fi
    [[ -f "$dir/$entry" ]] || die "Missing $dir/$entry"
}

create_env() {
    local prefix="$root/$1"
    shift
    if [[ -d "$prefix/conda-meta" ]]; then
        echo "Reusing $prefix"
    elif [[ -e "$prefix" || -L "$prefix" ]]; then
        die "Unexpected environment path $prefix; nothing overwritten"
    else
        "$conda_bin" create --yes --prefix "$prefix" --override-channels \
            -c conda-forge -c bioconda --strict-channel-priority "$@"
    fi
}

if [[ "$pipeline" != mito ]]; then
    checkout ITSME "$its_dir" "$its_url" itsme.v2.sh "$update_its"
    echo "ITSME script: $its_dir/itsme.v2.sh (use --itsme-script for a custom location)"
fi
checkout MitoMine "$mito_dir" "$mito_url" mitomine_engine.py "$update_mito"
if "$envs"; then
    if [[ "$pipeline" != mito ]]; then
        create_env itsme python=3.11 'biopython>=1.83' bowtie2 'samtools>=1.15' bcftools \
            spades 'blast>=2.14' itsx bbmap trimmomatic flash2 pigz seqkit
    fi
    if [[ "$pipeline" != its ]]; then
        create_env mito_workflow python=3.11 'biopython>=1.83' 'blast>=2.14' fastp spades megahit minimap2
        create_env mito-novoplasty novoplasty perl
        create_env getorganelle getorganelle
        create_env mito-mitofinder mitofinder
        create_env mito-mtgrasp mtgrasp
        create_env mito-mitos2 'mitos>=2'
    fi
fi
echo "Next: prepare references for $pipeline in DATABASES.md, then run ./mitsscan --pipeline $pipeline --help"
