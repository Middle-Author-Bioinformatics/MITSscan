"""Exercise public installation modes with isolated Conda and source directories."""
from pathlib import Path
import json
import os
import sys
import shutil
import subprocess

import pytest
from test_pipeline import fixture

ROOT = Path(__file__).resolve().parents[1]
MITO = {'mito_workflow', 'mito-novoplasty', 'getorganelle', 'mito-mitofinder',
        'mito-mtgrasp', 'mito-mitos2'}


@pytest.mark.parametrize('mode,expected', [
    ('its', {'itsme'}), ('mito', MITO), ('both', MITO | {'itsme'})])
def test_selected_environments_and_reuse(tmp_path, mode, expected):
    checkout = tmp_path/'code with spaces'/'MITSscan'
    checkout.mkdir(parents=True)
    shutil.copy(ROOT/'install.sh', checkout)
    for name, entry in [('MitoMine','mitomine_engine.py'), ('ITSME','itsme.v2.sh')]:
        folder = checkout.parent/name
        folder.mkdir()
        if name != 'ITSME' or mode != 'mito':
            (folder/entry).touch()
    base = tmp_path/'custom conda'
    conda = tmp_path/'conda'
    conda.write_text('''#!/bin/bash
set -eu
if [[ "$1" == info && "$2" == --base ]]; then echo "$TEST_BASE"; exit 0; fi
[[ "$1" == create && "$3" == --prefix ]]
mkdir -p "$4/conda-meta"
echo "$*" >> "$TEST_BASE/log"
''')
    conda.chmod(0o755)
    env = dict(os.environ, TEST_BASE=str(base), MITO_CONDA_EXE=str(conda))
    for key in ('ITSME_DIR', 'MITOMINE_DIR', 'MITO_ENV_ROOT'):
        env.pop(key, None)
    command = ['bash', str(checkout/'install.sh'), '--pipeline', mode]
    subprocess.run(command, env=env, check=True)
    assert not base.exists()
    for _ in range(2):
        subprocess.run(command+['--with-envs'], env=env, check=True)
    assert {p.name for p in (base/'envs').iterdir()} == expected
    assert len((base/'log').read_text().splitlines()) == len(expected)


def test_bad_mode_fails_before_checkout(tmp_path):
    shutil.copy(ROOT/'install.sh', tmp_path)
    result = subprocess.run(['bash', str(tmp_path/'install.sh'), '--pipeline', 'invalid'],
                            capture_output=True, text=True)
    assert result.returncode and 'Choose --pipeline' in result.stderr


def test_public_help():
    result = subprocess.run(['bash', str(ROOT/'mitsscan'), '--help'],
                            env=dict(os.environ, MITO_PYTHON=sys.executable),
                            check=True, capture_output=True, text=True)
    assert '--pipeline {its,mito,both}' in result.stdout
    assert 'mitolooper' not in result.stdout.lower()


@pytest.mark.parametrize('mode', ['its', 'mito', 'both'])
def test_public_command_runs_only_selected_branches(tmp_path, mode, fixture):
    data = fixture
    args = data['argv']
    if mode == 'its':
        # Exercise the documented mode without a sample sheet or mito databases.
        args = [str(data['reads']), '--config', str(tmp_path/'config.json'),
                '-o', str(data['out'])]
    if mode != 'mito':
        args += ['--itsme-db', str(data['itsmedb'])]
    (tmp_path/'scenario.json').write_text(json.dumps({
        'trace':str(data['trace']), 'sequence':str(tmp_path/'sequence.txt'),
        'methods':{'novoplasty':{'circular':True,'complete':True}}, 'fail':[]}))
    run = subprocess.run(['bash', str(ROOT/'mitsscan'), '--pipeline', mode, *args],
                         env=dict(os.environ, MITO_PYTHON=sys.executable),
                         capture_output=True, text=True)
    assert run.returncode == 0, run.stdout + run.stderr
    tools = [json.loads(row)['tool'] for row in data['trace'].read_text().splitlines()]
    assert ('itsme' in tools) == (mode != 'mito')
    assert ('novoplasty' in tools) == (mode != 'its')
    assert (data['out']/'dashboard.html').is_file()
