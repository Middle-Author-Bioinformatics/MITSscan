#!/usr/bin/env bash
set -euo pipefail
entry="$1"
shift
[[ -f "$entry" ]] || { echo "Missing controller: $entry" >&2; exit 1; }
conda_bin="${MITO_CONDA_EXE:-${CONDA_EXE:-$(type -P conda || true)}}"
if [[ -z "$conda_bin" && -n "${MITO_ENV_ROOT:-}" ]]; then
    conda_bin="${MITO_ENV_ROOT%/envs}/bin/conda"
fi
if [[ -x "$conda_bin" ]]; then
    export MITO_CONDA_EXE="$conda_bin"
    if [[ -z "${MITO_ENV_ROOT:-}" ]]; then
        base="$("$conda_bin" info --base)"
        export MITO_ENV_ROOT="$base/envs"
    fi
fi
if [[ -n "${MITO_PYTHON:-}" ]]; then
    exec "$MITO_PYTHON" "$entry" "$@"
fi
if [[ -x "$conda_bin" ]]; then
    for name in mito_workflow itsme; do
        prefix="$MITO_ENV_ROOT/$name"
        if [[ -x "$prefix/bin/python" ]]; then
            exec "$conda_bin" run --no-capture-output -p "$prefix" python "$entry" "$@"
        fi
    done
fi
exec python3 "$entry" "$@"
