# jobarrayeff

[jobarrayeff](jobarrayeff) prints a summary of the CPU, memory and GPU efficiency of the jobs of a job array,
one line per job, followed by a summary over all jobs.
For the full report of a single job use [jobeff](jobeff.md).
[jobmail](jobmail.md) adds the ``jobarrayeff`` report to the summary mail of a job array.

Back to the [list of job scripts](README.md).

## Usage

```
jobarrayeff [Options] [ArrayJobid]
       Print the CPU, memory and GPU efficiency of each job of a Slurm job array.
       The job array may be given by its Jobid or SLUID, or by any of its jobs: an array job
       such as 1234_5, or its raw Jobid or SLUID. All jobs of the array are shown.
       If omitted, the environment variable SLURM_ARRAY_JOB_ID is used.
       Options:
       -h    Help menu
       -d    Debug mode: display raw Slurm data
       -m N  Omit the table of jobs if the array has more than N jobs listed (only the summary is printed)
```

A job array may have very many jobs, so ``jobarrayeff`` prints only the main efficiency numbers of each job,
whereas ``jobeff`` prints the full report of a single array job.
The array may also be given by the raw ``Jobid`` of one of its jobs (as in ``SLURM_JOB_ID``, or the ``Job ID`` line of ``jobeff``),
and the report then shows all jobs of the array.

## The report

The data of all jobs are read with a single ``sacct`` call, and the job steps of running jobs with a single ``sstat`` call.
The report contains:

* The SLUID of the job array (if your Slurm version has SLUIDs), the array range with its number of jobs,
  and the number of jobs found in the Slurm database and queue.
  The array range is read from the ``sacct`` field ``SubmitLine`` (Slurm 23.02 and later), if it was given
  on the ``sbatch`` command line with ``-a`` or ``--array`` (an ``#SBATCH --array`` line in the job script is not recorded there).
  A range given as a list, such as ``0,1,2,3,7``, is printed compressed as ``0-3,7``.
  Array jobs which were cancelled while pending have no record in the Slurm database,
  so the jobs of the array range without a record are listed as ``No Slurm record``.
  If the array range is unknown, the gaps between the jobs found are listed instead.
* Job name, user/group with the user's full name, account, partition, and the nodes, cores, memory and GPUs per job
  which Slurm allocated to the jobs (for example the partition's ``DefMemPerCPU`` if no memory was requested).
  If the jobs were allocated different amounts, the range is shown.
  The memory is the total per job, and per core or per node as it was requested (as in ``jobeff``).
  For multi-node jobs the cores and GPUs per node are also shown (the average, if they are unevenly distributed).
  If the array was submitted to several partitions, the partition list is read from the ``sbatch`` command line (``SubmitLine``),
  or else from the jobs not started. If neither has it, the partitions in which the jobs ran are listed.
* For each job (sorted by the array index): state, the partition in which the job ran, elapsed time, CPU efficiency, memory used and memory efficiency,
  calculated as in ``jobeff``.
  If the jobs were allocated GPUs, also the GPU utilization (the average per GPU, as in ``jobeff``) and the GPU memory used.
* The jobs not started, which are read with ``squeue`` while the array is in the queue
  (``slurmctld`` may have split pending jobs off from the array record before they are in the Slurm database),
  and otherwise from ``sacct``. Jobs which were cancelled before they started are also listed here.
  They are printed as compressed ranges per state, with the array throttle (if any), such as ``1234_[14-35%14] (PENDING)``.
  If no array job has started yet, the requested cores, memory and GPUs per job are shown.
* Running jobs are shown as ``n/a`` if ``sstat`` gives no data for them:
  ``sstat`` contacts ``slurmd`` on the compute nodes, which may not be reachable from a login node.
  ``slurmd`` gives the usage of running jobs only to the job owner, ``root`` and the ``SlurmUser``:
  for other users a warning about this is printed.
  The last array job to start has the ``ArrayJobID`` as its raw ``Jobid``, and for that ID ``sstat`` lists the steps
  of all the running jobs of the array, so ``jobarrayeff`` counts each step only once.
* A summary over all jobs: the number of jobs in each state, the min/max and total CPU efficiency,
  the min/max/average memory efficiency and the largest memory used, and for GPU jobs the min/max/average
  GPU utilization and the largest GPU memory used.
  A warning is printed if the average GPU utilization per GPU is below 10% (the ``gpu_util_threshold`` variable in ``jobarrayeff``).

## Exit codes

The exit codes are as for [jobeff](jobeff.md#exit-codes), except that 4 means that the job is not a job array.

## Example

<details>
<summary>Example output from <code>jobarrayeff</code> (click to open)</summary>

```
Efficiency report for Slurm job array 11504553
==============================================

Job SLUID:          s8FXMA28F48N00
Array range:        1-3 (3 jobs)
Jobs found:         3
JobName:            array_test
User/Group:         user1/group1 (Full Name)
Account:            account1
Partition:          xeon24el9_test
Nodes per job:      1 (allocated)
Cores per job:      1 (allocated)
Memory per job:     9.77 GB (allocated, 9.77 GB/core)

Job ArrayId      State         Partition           Elapsed  CPU eff    Mem used  Mem eff
11504553_1       COMPLETED     xeon24el9_test     00:00:30    0.08%     2.23 MB    0.02%
11504553_2       COMPLETED     xeon24el9_test     00:00:30    0.08%     2.23 MB    0.02%
11504553_3       COMPLETED     xeon24el9_test     00:00:30    0.08%     2.09 MB    0.02%

Jobs listed:        3 (COMPLETED 3)
CPU efficiency:     min 0.08%, max 0.08%, total 0.08% of 00:01:30 core-walltime
Memory efficiency:  min 0.02%, max 0.02%, avg 0.02% (largest memory used 2.23 MB)
```

</details>
