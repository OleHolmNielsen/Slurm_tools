# showjob

[showjob](showjob) shows the status of a Slurm job.
Both queue information and accounting information is printed, including the CPU, memory and GPU usage of each job step,
and the relevant limits for pending job reasons.

Back to the [list of job scripts](README.md).

## Usage

```
showjob <jobid | jobid_arraytaskid | SLUID>
```

The job can be specified by its numeric ``jobid``, by an array task as ``jobid_arraytaskid`` (for example ``showjob 11340632_11``),
or by its SLUID (*Slurm Lexicographically-sortable Unique ID*, for example ``showjob s8FXM83YXNWJ00``).
A SLUID is converted to the jobid by looking first in the queue (``squeue``) and then in the Slurm database (``sacct``),
and the line ``SLUID <sluid> is JobID <jobid>`` is printed.
Note that the Slurm database has a separate SLUID per job record, which changes when a job is requeued or resized.

A numeric ``jobid`` may also be the raw JobID of an array job (as in ``SLURM_JOB_ID``, or the ``Job ID`` line of ``jobeff``).
That job is then shown as ``jobid_arraytaskid``, and the line ``JobID <jobid> is array job <jobid_arraytaskid>`` is printed.
The last array job to start has the ``ArrayJobID`` as its raw JobID, so ``showjob 1234`` shows that job (such as ``1234_35``),
not the whole array. Use [jobarrayeff](jobarrayeff.md) for a summary of all jobs of the array.

## Requirements

* GNU awk (``gawk``) version 4.0 or newer. The script checks this and stops with an error message if ``gawk`` is missing or too old.
* The ``showuserlimits`` command from [Slurm_tools](https://github.com/OleHolmNielsen/Slurm_tools/) is used for some pending job reasons.
  It is optional: if it is not installed, a message is printed only when it would have been used.
* A Slurm version with SLUID support (Slurm 24.11 or newer) for the SLUID argument.

## Jobs in the queue

For a job in the queue ``showjob`` prints:

* A job summary: user, account, submit time, state, number of CPUs, the time limit and the ``TRESRunMin`` (CPUs times time limit in minutes).
  A time limit such as ``UNLIMITED`` is reported as such, and then the ``TRESRunMin`` cannot be calculated.
* For a pending job, the reason why it is pending, with more information for these reasons:
  * ``AssocGrpCPURunMinutesLimit``, ``AssocGrpCPUMinutesLimit``, ``AssocGrpCpuLimit``, ``AssocGrpGRES`` and ``AssocMaxJobsLimit``:
    what the job requires, the current usage of the user in the job's account, and the limits from ``showuserlimits``.
    For ``AssocGrpGRES`` the GRES request is found whether it was given per job (``--gpus``), per node (``--gres``), per socket or per task.
    If the job was submitted to several partitions, the limits for all partitions are shown.
  * All QOS reasons (``QOSGrpCpuLimit``, ``QOSMaxCpuPerUserLimit``, ``QOSMaxJobsPerUserLimit``, ``QOSMaxWallDurationPerJobLimit`` etc.):
    the TRES and time limit requested by the job, and the limits that are set in the job's QOS, with their current usage,
    for the whole QOS and for the job's account and user (from ``scontrol show assoc_mgr flags=qos``).
    If a partition of the job has a partition QOS, its limits are shown as well.
  * ``Dependency`` and ``DependencyNeverSatisfied``: the job's dependency.
* The queued job information from ``scontrol --details show job``.
* The E-mail notification settings (``MailUser`` and ``MailType``), if the user requested E-mail notification
  with ``sbatch --mail-user`` or ``--mail-type`` in the job script or on the command line.
* When the job has started (any state except ``PENDING``, for example ``RUNNING``, ``SUSPENDED`` or ``COMPLETING``),
  the accounting information described below.

Pending array jobs which have not been split off from the array record (such as ``1234_[5-30]``) have the ``ArrayJobID`` as their raw JobID.
If that jobid is given while several jobs of the array are in the queue, ``showjob`` lists the array jobs and asks you to select one of them.
For a heterogeneous job the job summary is for the first component, and the queued job information is for all components.

Example of the additional information for a job pending with a QOS reason:

```
Information about QOSMaxCpuPerUserLimit:
This job requests TRES: cpu=96,mem=720000M,node=1,billing=384
This job has a time limit of: 10:00:00

Limits of QOS high (the QOS of the job), with the current usage in parentheses:
   The whole QOS high:
      MaxWallPJ=600 (minutes)
      MaxTRESPJ=cpu=1000
   Account account1 in QOS high: no limits
   User user1 in QOS high:
      MaxTRESPU=cpu=1000(192)
```

## Accounting information

For a job that is no longer in the queue, or that has started, ``showjob`` prints the accounting information from the Slurm database:

* The job parameters and job details (``sacct``).
* The resource usage of each job step (the batch step and the ``srun`` steps, and for a job array the steps of each array task):
  elapsed time, CPUs, CPU time and CPU utilization, memory used, allocated and utilization,
  and for jobs with GPUs also the GPUs, average GPU utilization and maximum GPU memory,
  and the energy consumed by each step if Slurm has measured it.
  Finished steps are read from the Slurm database with ``sacct``, and running or suspended steps are read with ``sstat``.
  * CPU util = CPU time / (Elapsed * CPUs).
  * Mem used = the sum over the tasks of the peak memory of each task (``TRESUsageInTot mem``).
  * Max GPU mem is shown as reported by Slurm (``TRESUsageInMax gres/gpumem``).
  * Energy consumed = the energy of the step in kWh and Joules (``ConsumedEnergyRaw``), so far for running steps.
    The column is only shown if Slurm has measured the energy, which requires energy accounting (``AcctGatherEnergyType`` in ``slurm.conf``).
    Values above 10 GJ (2778 kWh) are shown as ``n/a``, as former Slurm bugs sometimes gave astronomically large values (the ``max_energy`` variable in ``showjob``).
    Slurm measures the energy of entire nodes, so the energy includes any other jobs that ran on the same nodes.
  * Steps without usage data (such as the ``extern`` step) are not shown.
    If ``sstat`` cannot get the usage of a running step, the step is shown with blank values and a note.
* The ``SubmitLine`` and ``WorkDir`` of the job (each different line is printed once for a job array).
* The user's fairshare information (``sshare``).
* The batch script, if ``AccountingStoreFlags=job_script`` is enabled in ``slurm.conf``.
  For a job array the batch script is printed only once, since all array tasks use the same batch script.

A job array may have very many array tasks and job steps,
so each accounting table prints at most 50 lines, followed by a note about how many lines were not shown.
This maximum may be changed with the environment variable ``SHOWJOB_MAXLINES``, for example:
```
SHOWJOB_MAXLINES=200 showjob 11340632
```

The accounting information may only be inquired by the job owner or by root.
Normal users can usually only see their own jobs with ``sacct``, so for other jobs ``showjob`` reports
that the job was not found in the Slurm database, or that it is not visible to you.

## Exit codes

The exit code of ``showjob`` is 0 on success,
and 1 for usage errors, if ``gawk`` is missing, if the job or SLUID was not found or is not visible to you,
if the record of pending array jobs was given while several jobs of the array are in the queue, or if the job belongs to another user.

## Example

<details>
<summary>Example output from <code>showjob</code> for a job that has ended (click to open)</summary>

```
Job 11290700 is not in the current Slurm queue

Accounting information from the Slurm database:

Job parameters for jobid 11290700:
   JobID JobName  User  Account Partition Timelimit 
-------- ------- ----- -------- --------- --------- 
11290700  gpujob user1 account1   a100el9  00:10:00 

Job details information for jobid 11290700:
   JobID              Submit            Eligible               Start  Elapsed                 End  CPUTime NNodes NCPUS ExitCode NodeList     State 
-------- ------------------- ------------------- ------------------- -------- ------------------- -------- ------ ----- -------- -------- --------- 
11290700 2026-11-18T08:35:37 2026-11-18T08:35:37 2026-11-18T08:35:38 00:01:40 2026-11-18T08:37:18 00:53:20      1    32      0:0    sd652 COMPLETED 

Resource usage per job step for jobid 11290700:
----------------------------------------------
JobID          State      Elapsed CPUs CPU time CPU util Mem used Mem alloc Mem util GPUs Avg GPU util Max GPU mem       Energy consumed 
-------------- --------- -------- ---- -------- -------- -------- --------- -------- ---- ------------ ----------- --------------------- 
11290700.batch COMPLETED 00:01:40   32 00:00:01       0%    18.2M     31.2G       0%    1           0%           0 0.0231 kWh (83.02 kJ) 
CPU util = CPU time / (Elapsed * CPUs)
Mem used = sum over the tasks of the peak memory of each task (TRESUsageInTot mem)
Max GPU mem is shown as reported by Slurm (TRESUsageInMax gres/gpumem)
Energy consumed = energy of the step measured by Slurm (ConsumedEnergyRaw), so far for running steps
Slurm measures the energy of entire nodes, so it includes any other jobs on the same nodes

SubmitLine:
-----------
sbatch gpujob.sh

WorkDir:
--------
/home/user1

User fairshare information:
...
```

</details>
