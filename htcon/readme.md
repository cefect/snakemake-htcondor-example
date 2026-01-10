# HTC Snakemake handler scipts

Created these instead of using the confusing python script

# SETUP

# USAGE


## interactive AP
see `./README_cef.md`
 

## schedd mode ------------------------------------------------------------
passing snakemake to a local universe job. best for long jobs. persists after shell closes. 


### model
- AP: submits the `.sub` file into HTCondor to start the AP control/driver job (`universe=local`).
- AP HTCondor job: inherits the local environment and runs from `$pwd` (sees your files): 1) runs `process.sh`, which invokes the full `snakemake` scheduler call to submit EP worker jobs.
- HTCondor (worker slot): launches the EP worker node for each job.
- EP worker node: runs `wrapper.sh`, which invokes `snakemake` again for the specific rule/job.

### snippet
```bash
cd /home/sbryant8/LS/09_REPOS/snakemake-htcondor-example
SUBMIT_FILE="htcon/sm-manager-process.sub"

#clear logs and cancel jobs?
rm -rd .snakemake/log logs outputs

#make sure everything is saved (Ctrl + Alt + S)

#submit and watch the que
condor_submit $SUBMIT_FILE & condor_watch_q

#or stream the sm-mannger's log file
tail -F htcondor/logs/4628561_1763855682_snake-handler/stderr.log
```
