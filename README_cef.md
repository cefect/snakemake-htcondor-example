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

# USAGE

## AP executor
```bash
#clear the logs and outputs
rm -rd logs outputs

#make sure everything is saved (Ctrl + Alt + S)

#start the snakemake on the AP
snakemake --profile profile --htcondor-jobdir logs
```
this is suprsingly slow... mostly jobs sitting in que? 
`condor_watch_q` doesn't seem to work with this. 

[issue](https://github.com/htcondor/snakemake-executor-plugin-htcondor/issues/16)