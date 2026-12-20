# psjob

[psjob](psjob) prints the ``ps`` process status on a job's node-list, but excludes system processes.
The scratch disk usage with Slurm *job_container/tmpfs* (if configured) is printed.
GPU usage may also be printed.

Back to the [list of job scripts](README.md).

## Usage

```
psjob [-c columns | -h] <jobid>
```

The job is given by its ``jobid``, or for an array job as ``jobid_arraytaskid``.
A numeric ``jobid`` may also be the raw JobID of an array job (as in ``SLURM_JOB_ID``, or the ``Job ID`` line of ``jobeff``),
which is then used as ``jobid_arraytaskid``. The last array job to start has the ``ArrayJobID`` as its raw JobID,
so ``psjob 1234`` shows that job (such as ``1234_35``). If a job array with several jobs in the queue is given otherwise
(by the record of its pending jobs, such as ``1234_[36-99]``), ``psjob`` asks you to select one of the array jobs.

Requires [ClusterShell](https://clustershell.readthedocs.io/en/latest/intro.html).

## GPU monitoring

The ```psjob``` script can also monitor the job's GPU usage using the ```gpustat``` tool from https://github.com/wookayin/gpustat.
If the the job uses ```gres/gpu``` on nodes with GPUs, the ```gpustat``` tool is used to display GPU usage.
If ```gpustat``` isn't installed, set the variable ```enable_gpustat=0``` in the ```psjob``` script.

All GPU nodes should have this tool installed.
On EL8 systems:
```
dnf install gcc python3 python3-pip python3-devel
python3 -m pip install setuptools-scm
python3 -m pip install gpustat 
```

## Example

Example output from ```psjob```:

```
JOBID     TASKS USER      START_TIME          TIME          TIME_LIMIT    
3381322   1     user1     2021-01-19T22:42:23 10:16:01      2-00:00:00    
NODELIST: d064
---------------
d064
---------------
  PID NLWP S USER      STARTED     TIME %CPU   RSS COMMAND
27673    1 S user1    22:42:27 00:00:00  0.0  1372 /bin/bash -l /var/spool/slurmd/job3381322/slurm_s
27675    3 R user1    22:42:27 10:15:35 99.9 242464 python3 /home/user1/wlda/atomic_benchma
27676    5 S user1    22:42:27 00:00:00  0.0 15132 orted --hnp --set-sid --report-uri 8 --singleton-
Total: 3 processes and 9 threads
Uptime: 08:58:25 up 8 days, 12:01,  0 users,  load average: 2.01, 2.02, 2.04
```
