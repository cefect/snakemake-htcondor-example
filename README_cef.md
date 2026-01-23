# CHTC's HTCondor Snakemake Executor Plugin example

see:
- [gsheet](https://docs.google.com/spreadsheets/d/1V9UqSPr0J4K9LYhPyedhPrigVuu_fHDirzufPMrvEvU/edit?gid=1462776922#gid=1462776922)
- [plugin CHTC fork](https://github.com/htcondor/snakemake-executor-plugin-htcondor)
- [example my fork](https://github.com/cefect/snakemake-htcondor-example/tree/cef_implement/htcondor)
- [official documentation](https://snakemake.github.io/snakemake-plugin-catalog/plugins/executor/htcondor.html)

# setup
NOTE: this is not a great setup and not really what I have currently. better to install following snakemake official docs. and use miniforge not anaconda
something like:
 ```bash
#install conda into your shell on the login node
#NO! use miniforge!
#wget https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-x86_64.sh
sh Miniconda3-latest-Linux-x86_64.sh

#say no to hooks. activate manually instead
eval "$(/home/sbryant8/miniconda3/bin/conda shell.bash hook)"

#clean out propritary conda channels
rm /home/sbryant8/miniconda3/.condarc


cat > ~/.condarc << 'EOF'
channels:
  - conda-forge
  - bioconda
channel_priority: strict
EOF

# add mamaba to the base environmnet
conda install mamba -n base -c conda-forge

#build the snakemake environment
mamba env create --strict-channel-priority -f env.yaml --name snakey


# check it
snakemake --version
9.6.2
```

### environment file
```bash
name: snakemake-env
channels:
  - conda-forge
  - bioconda
dependencies:
  - snakemake==9.6.2
  - pip
  - pip:
    - git+https://github.com/htcondor/snakemake-executor-plugin-htcondor.git
```

## update the executor plugin
```bash
#from within the conda environment
pip install --upgrade --force-reinstall git+https://github.com/htcondor/snakemake-executor-plugin-htcondor.git
```

## creating a new AP environment
its nice if the AP environment matches that of the deploy image (roughly)
```bash
# add conda hoooks
eval "$(/home/sbryant8/miniconda3/bin/conda shell.bash hook)"   
conda config --set channel_priority strict

# create a new conda environment from your jobs deploy environment
env_name="usf_events"
env_file="container/environment.yml"

conda env create --name ${env_name} --file ${env_file}
```

usually, our containerized jobs layer snakemake  ontop of the conda environment.
so we echo that pattern here.

```bash
conda run -n ${env_name} python -m pip install \
        "snakemake[reports,messaging,pep]==9.6.2" \
        "pulp<3" \
        "snakemake-executor-plugin-htcondor @ git+https://github.com/cefect/snakemake-executor-plugin-htcondor@v2026.01.23"

```
# USAGE

## general advice
- start small with a dummy rule and AP execution
- check the below gotchas (everything must be transferred excplicitly, image must have clean entrypoint)
- run w/ verbose logging to see what is happening
- use relative paths (everything has to be in /home?)

## snakefile
nice to use a dummy rule to make sure everything is wired:
```python
rule dummy_test:
    """A dummy test rule to probe remote argument flow."""
    input:
        *COMMON_INPUTS
    output:
        touch(str(OUT_DIR / "dummy_test.txt"))
    log:
        str(OUT_DIR / "dummy_test.log")
    run:
        import sys, json
        from pathlib import Path

        info = {
            "argv": sys.argv,
            "cwd": os.getcwd(),
            "env": {k: v for k, v in list(os.environ.items())[:40]},
        }
        Path(log[0]).write_text(json.dumps(info, indent=2))
        print("Dummy test rule executed.")
```

## Interactive
```bash
#say no to hooks. activate manually instead
eval "$(/home/sbryant8/miniconda3/bin/conda shell.bash hook)"
conda activate snakey

#check
snakemake --version
#9.6.2

#clear the logs and outputs
rm -rd logs outputs

#make sure everything is saved (Ctrl + Alt + S)

#dry run (w/ workaround)
snakemake -n --profile profile --htcondor-jobdir logs --shared-fs-usage input-output

#full run
snakemake --profile profile --htcondor-jobdir logs
snakemake --profile profile --htcondor-jobdir logs --verbose
```
this is suprsingly slow... mostly jobs sitting in que? 
`condor_watch_q` doesn't seem to work with this. 

[issue](https://github.com/htcondor/snakemake-executor-plugin-htcondor/issues/16)

## Scheduler (local universe)
see 


# GoTCHAs!

### htcondor as a name
use `htcon` to avoid conflicts with the `htcondor` python bindings

### argument passing
no arguments passed to wrapper script. check the container entrypoint and conda activation
```bash
# make conda env tools always available without needing conda activate
ENV CONDA_ENV_NAME=${conda_env}
ENV CONDA_PREFIX=/opt/conda/envs/${CONDA_ENV_NAME}
ENV PATH=${CONDA_PREFIX}/bin:/opt/conda/bin:${PATH}

# ensure the image does NOT impose an ENTRYPOINT/CMD that can swallow argv.
ENTRYPOINT []
CMD []
```

### file transfer
 need to excplictly set all files to be transferred to the EP. see [issue](https://github.com/htcondor/snakemake-executor-plugin-htcondor/issues/20)

set an env var (`SNAKEMAKE_EP`) in the wraper script to tell snakemake where it is. 

 ```bash
 # HTC executor setup ------------------
# snakefile is run once on the AP (for scheduling), where jobs are submitted to the EP (based on the rule)
# anything needed on the EP needs to be excplicitly referenced in the 'input' directive (during AP spinup)
# this is used to build the EP sandbox (by the AP and condor)
# From the EP sandbox, the snakefile is invoked again (for a single job/rule) to build the directives. 
# i.e., params are rebuilt on the EP... not passed from the EP... so everything touched by the top-level needs to be called in EACH rule's 'input' (so it can be shipped to the EP)
def _is_ep():
    try:
        return os.environ.get("SNAKEMAKE_EP", "0") == "1"
    except Exception:
        return False

if _is_ep():
    print("on EP")
    COMMON_INPUTS = []
else:
    #snakemake executor plugin only transfers 'input' and 'config' to the sandbox
    # using this variable to simplify specifying objects that should always be transferred
    def collect_common_inputs(search_dirs, extensions):
        """Gather relative file paths for matching extensions under search_dirs."""
        paths = []
        for rel_dir in search_dirs:
            base = REPO_ROOT / rel_dir
            if not base.exists():
                warnings.warn(f"collect_common_inputs: missing dir: {base}")
                continue
            for ext in extensions:
                for fp in base.rglob(f"*{ext}"):
                    if fp.is_file():
                        paths.append(str(fp.relative_to(REPO_ROOT)))
        return sorted(set(paths))


    COMMON_INPUTS = collect_common_inputs(
        search_dirs=["workflow", "external/RIM2D_py/src", "external/RIM2D/docs"],
        extensions=[".py", ".tsv"],
    )
    COMMON_INPUTS.append('parameters.py')

    print('not on EP')
```

### aboslute filepaths are not preserved
see [issue](https://github.com/htcondor/snakemake-executor-plugin-htcondor/issues/22)

### group resource calculations.
Must be numeric (string resources are not recognized).

- `request_memory`: MB!
- `request_disk`: kb!

see [issue](https://github.com/htcondor/snakemake-executor-plugin-htcondor/issues/25)

WARNING: groups will be ignored if there is a flat DAGS

### EP stderr/stdout
only transferred upong sucessufl completion?
