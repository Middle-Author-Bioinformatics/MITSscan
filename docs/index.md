# MITSscan

<img src="assets/itsmito-logo.png" alt="MITSscan circular and linear DNA logo" width="144">

Recover mitochondrial genomes and nuclear ITS/rDNA sequences, then explore the
retained sequences, annotations and evidence in a portable HTML dashboard.

| Component | Responsibility |
| --- | --- |
| MITSscan | Unified controller, reference choice, validation, cleanup and reporting |
| MitoMine | Standalone mitochondrial recovery and annotation |
| ITSME | Separate repository for targeted nuclear rDNA recovery, called by MITSscan |

Start with [software installation](installation.md), then
[database preparation](databases.md), then [run an analysis](usage.md).

Select `--pipeline its`, `--pipeline mito`, or `--pipeline both` with
`./mitsscan`. The same choices apply to `bash install.sh`. Add
`--with-envs` to install the required software.

See [results](results.md), [operations](operations.md) and [troubleshooting](troubleshooting.md).
