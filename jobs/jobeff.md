# jobeff

[jobeff](jobeff) prints the CPU, memory and GPU efficiency, and the energy consumption, of a completed or running job.
It may be used by itself on the command line, from inside a running Slurm job, or with [jobmail](jobmail.md)
to add the report to the E-mail notifications from ``slurmctld``.
For a summary of all the jobs of a job array use [jobarrayeff](jobarrayeff.md).
See [Job efficiency reports](README.md#job-efficiency-reports) for the GPU and energy accounting which the reports can use.

Back to the [list of job scripts](README.md).

## Usage

```
jobeff [Options] [Jobid | SLUID]
       The job may be given by its Jobid or its Slurm SLUID.
       If omitted, the environment variable SLURM_JOB_ID is used.
       Options:
       -h    Help menu
       -d    Debug mode: display raw Slurm data
```

The job can be specified by its numeric ``Jobid`` or by its SLUID (*Slurm Lexicographically-sortable Unique ID*),
for example ``jobeff 11293137`` or ``jobeff s8FXM7QBF5ED00``, provided that the ``sacct -j`` option of your Slurm version accepts a SLUID.
Inside a Slurm job the argument can be omitted, since ``jobeff`` then reads the job ID from ``SLURM_JOB_ID``.
An explicit ``Jobid`` or SLUID takes precedence. If none is given, an error message is printed and the exit code is 1.

For a job array, the ``ArrayJobID`` (such as ``1234``) is also the raw ``Jobid`` of the last array job to start
(and its ``SLURM_JOB_ID``), so ``jobeff 1234`` reports that job (such as ``1234_35``), not the whole array.
Use [jobarrayeff](jobarrayeff.md) for a summary of all jobs of the array.

## The report

The job efficiency data are read from the Slurm database with ``sacct``.
For a running job, the statistics so far are printed, and the job steps still running are read with ``sstat``.
``sstat`` contacts ``slurmd`` on the compute nodes, which may not be reachable from a login node:
if ``sstat`` gives no data, the CPU, memory and GPU usage of a running job are shown as ``n/a``, with a note.
``slurmd`` gives the usage of a running job only to the job owner, ``root`` and the ``SlurmUser``:
for other users the usage is left out of the report, with a warning.
For the last array job to start, whose raw ``Jobid`` is the ``ArrayJobID``, ``sstat`` lists the steps
of all the running jobs of the array, so ``jobeff`` uses only the steps of the job itself.
The report contains:

* Job ID, Array Job ID (for array tasks, with a hint to run ``jobarrayeff`` for a summary of all jobs of the array), Job SLUID, job name (``JobName``), cluster, partition, node list, user/group with the user's full name (from the passwd GECOS field, if available), Slurm account, working directory (``WorkDir`` from ``sacct``) and job state with exit code.
* Submit, start and end times, and the elapsed time.
* Number of nodes and cores per node.
* CPU time used and CPU efficiency relative to the core-walltime.
* Memory used and memory efficiency relative to the allocated memory (per core or per node).
  The memory request type is read from ``sacct --json`` and requires the [jq](https://jqlang.org/) tool;
  without ``jq`` the memory is assumed to be allocated per node.
* GPUs per node (with the GPU type, if any), GPU utilization and GPU memory (min/max/average), if the job was allocated GPUs.
  The GPU utilization is shown per GPU: Slurm measures it per task as the sum over the GPUs used by the task,
  so ``jobeff`` divides it by the number of GPUs per task of each job step.
  A warning is printed if the max or average utilization per GPU is below 10% (the ``gpu_util_threshold`` variable in ``jobeff``).
* The energy consumed by the job in Joules and kWh, if Slurm has measured it (the ``sacct`` field ``ConsumedEnergyRaw``).
  Values above 10 GJ (2778 kWh) are reported as invalid (the ``max_energy`` variable in ``jobeff``), as former Slurm bugs sometimes gave astronomically large values.
  For a running job, the energy so far of the running job steps is read with ``sstat``.
  Slurm measures the energy of entire nodes, so the energy is only that of the job if it had the nodes to itself
  (``sacct`` field ``Exclusive=NODE``, from ``sbatch --exclusive``).
  Otherwise a note is printed if other jobs ran on the same nodes during the job (Mixed node state).
  Normal users can usually only see their own jobs with ``sacct``, so if the job did not allocate all CPUs of its nodes,
  a note says that the energy may include other jobs (except when ``jobeff`` is run by root or SlurmUser, the ``slurm_user`` variable in ``jobeff``).

Root, SlurmUser and Slurm administrators can see all jobs with ``jobeff``.
Whether normal users can see other users' jobs depends on ``PrivateData`` in ``slurmdbd.conf``
(account coordinators can see the jobs in their accounts).
If the Slurm database does not show the job, and the job is still in the queue and belongs to another user,
``jobeff`` says so (the owner is found with ``squeue``).

## Exit codes

The exit code of ``jobeff`` is 0 on success, 1 for usage errors, 2 if the job was not found
or ``sacct`` failed (for example when the Slurm database is not responding), 3 if the job belongs to another user and is not visible to you,
and 4 if the job has not started yet.

## Example

<details>
<summary>Example output from <code>jobeff</code> (click to open)</summary>

```
Efficiency report for Slurm job 11326159
========================================

Parameter           Value
---------           -----
Job ID:             11326159
Job SLUID:          s8FXM7Z40K2Q00
JobName:            gpu_test
Cluster:            niflheim
Partition:          h200el9
NodeList:           sd656
User/Group:         user1/group1 (Full Name)
Account:            account1
WorkDir:            /home/user1
State:              RUNNING (statistics so far)
Submit time:        2026-11-21T14:15:52
Start time:         2026-11-21T14:15:53
Elapsed time:       2-01:39:52
End time:           Unknown
Nodes:              1
Cores per node:     8
CPU Utilized:       3-09:18:13
CPU Efficiency:     20.46% of 16-13:18:56 core-walltime
Memory Utilized:    79.95 GB
Memory Efficiency:  99.94% of 80.00 GB allocated (10.00 GB/core)
Please note:        The task which had the largest memory consumption
                    differs by 100.02% from the average task max memory consumption
GPUs per node:      1 (h200)
GPU AllocTRES:      billing=256,cpu=8,gres/gpu:h200=1,gres/gpu=1,mem=81920M,node=1
GPU utilization:    min 87%, max 87%, avg 85% (per GPU, gres/gpu=1)
GPU memory:         min 21920M, max 21920M, avg 21920M (MB) (gres/gpu=1)
Energy consumed:    99 kWh (358.11 MJ)
                    Note: This is the energy of the entire nodes, which were shared with 5 other job(s)
                    (Mixed node state), so it is not the energy of this job alone
```

</details>

## Older Slurm versions

The SLUID (*Slurm Lexicographically-sortable Unique ID*) job field was added in Slurm 24.11,
and the ``sacct`` field ``Exclusive`` was added in Slurm 26.05.
``jobeff`` only requests these fields if they are listed by ``sacct --helpformat``, so it also works with older Slurm versions.
Without SLUID support the ``Job SLUID`` line is omitted (and a SLUID cannot be given as the argument).
Without the ``Exclusive`` field, ``jobeff`` cannot tell whether a job had its nodes to itself,
so it checks whether other jobs ran on the same nodes, as for non-exclusive jobs.
