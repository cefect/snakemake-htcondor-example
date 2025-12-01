# HTC Snakemake handler scipts

Created these instead of using the confusing python script

# SETUP

# USAGE


## AP executore
```bash
cd /home/sbryant8/LS/09_REPOS/snakemake-htcondor-example

eval "$(/home/sbryant8/miniconda3/bin/conda shell.bash hook)"

conda activate snakey


snakemake --dry-run --profile profile --htcondor-jobdir logs


## EP executor
```bash
cd /home/sbryant8/LS/09_REPOS/snakemake-htcondor-example
SUBMIT_FILE="htcondor/sm-manager-process.sub"

#clear logs and cancel jobs?
rm -rd htcondor/logs htcondor/snakemake  && condor_rm -constraint 'JobStatus==5'

#make sure everything is saved (Ctrl + Alt + S)

#submit and watch the que
condor_submit $SUBMIT_FILE && condor_watch_q

#or stream the sm-mannger's log file
tail -F htcondor/logs/4628561_1763855682_snake-handler/stderr.log
```