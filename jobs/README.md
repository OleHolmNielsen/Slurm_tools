Slurm job scripts
-----------------

Some convenient scripts for managing Slurm jobs.
The scripts with a **documentation** link have their own page with the details and example output.

### Jobs in the queue

* [showjob](showjob) Show the status of a Slurm job, with both queue and accounting information,
  the CPU, memory and GPU usage of each job step, and the relevant limits for pending job reasons.
  A raw JobID of an array job (as in ``SLURM_JOB_ID``) shows that array job as ``jobid_arraytaskid``.
  The accounting information is only shown to root and the job's owner.
  Each accounting table prints at most 50 lines (set ``SHOWJOB_MAXLINES`` to change this).
  **[Documentation](showjob.md)**
  ```
  showjob <jobid | jobid_arraytaskid | SLUID>
  ```

* [showarrays](showarrays) List the job arrays in the queue, one line per array with the number of its jobs
  running, pending and in other states.
  With ``-l`` the array jobs are listed (pending jobs as ranges such as ``1234_[5-30]``), and with ``-s`` the arrays
  are sorted by their number of pending jobs. ``-u`` and ``-a`` select your own job arrays or those of your default account
  (or of the given users or accounts).
  **[Documentation](showarrays.md)**
  ```
  showarrays [-h | -l | -s | -u [user] | -a [account]] [squeue-options]
  ```

* [psjob](psjob) ```ps``` process status on a job's node-list, but exclude system processes,
  with the scratch disk usage and the GPU usage.
  The job may be given as ``jobid``, ``jobid_arraytaskid``, or the raw JobID of an array job.
  ``-c`` sets the width of the ``ps`` lines (default 100 columns). Requires ClusterShell (``clush``).
  **[Documentation](psjob.md)**
  ```
  psjob [-c columns | -h] <jobid>
  ```

* [showjobreasons](showjobreasons) Show list of non-resource reasons for pending jobs, such as AssocGrpCpuLimit and AssocGrpNodeLimit.
  One line per user, account, partition and reason, with the number of jobs, their nodes and CPUs
  compared with the idle nodes and cores of the partition, and the user's full name.
  For jobs submitted to several partitions, the idle nodes and cores of all these partitions are shown.
  Long reasons (sentences) are printed as numbered notes below the table.
  The normal reasons ``Priority``, ``Resources`` and ``Dependency`` are omitted.
  Any options such as ``-p partition`` are given to ``squeue``.
  Requires [showpartitions](../partitions/) in the PATH.
  ```
  showjobreasons [squeue-options]
  ```

### Job efficiency reports

* [jobeff](jobeff) Print the CPU, memory and GPU efficiency, and the energy consumption, of a completed or running job.
  The job may be given by its jobid, ``jobid_arraytaskid`` or SLUID, and inside a job it defaults to ``SLURM_JOB_ID``.
  A raw JobID of an array job (such as the ``ArrayJobID``) reports that array job, not the whole array.
  For a running job the statistics so far are printed, with the usage of the running job steps from ``sstat``.
  **[Documentation](jobeff.md)**
  ```
  jobeff [-h | -d] [jobid | SLUID]
  ```

* [jobarrayeff](jobarrayeff) Print a summary of the CPU, memory and GPU efficiency of the jobs of a job array, one line per job.
  The array may be given by its jobid or SLUID, or by any of its jobs (``jobid_arraytaskid``, raw JobID or SLUID),
  and inside a job it defaults to ``SLURM_ARRAY_JOB_ID``. The jobs not started are listed as ranges per state,
  and a summary over all jobs gives the min/max and total CPU efficiency and the memory and GPU efficiency.
  With ``-m N`` only the summary is printed if the array has more than N jobs.
  **[Documentation](jobarrayeff.md)**
  ```
  jobarrayeff [-h | -d | -m N] [jobid | SLUID]
  ```

* [jobmail](jobmail) Slurm ```MailProg``` which adds a ```jobeff``` job efficiency report to the E-mail notifications from ``slurmctld``
  when a job has ended (a ``jobarrayeff`` report in the summary mail of a job array).
  Other notifications (such as when a job begins) are sent unchanged, and for arrays of more than 50 jobs
  only the summary of the ``jobarrayeff`` report is included.
  Install ``jobmail``, ``jobeff`` and ``jobarrayeff`` in ``/usr/local/bin`` and configure in ``slurm.conf``:
  ```
  MailProg=/usr/local/bin/jobmail
  ```
  **[Documentation and installation](jobmail.md)**

These are drop-in alternatives to the ``smail`` and ``seff`` scripts available from the ``slurm-contribs`` package.
Besides CPU and memory accounting, the present tools can also provide:

* **GPU accounting** using NVIDIA
  [NVML](https://wiki.fysik.dtu.dk/Niflheim_system/Slurm_installation/#configuring-slurm-with-nvml).
* **Energy consumption accounting** using
  [IPMI power monitoring](https://wiki.fysik.dtu.dk/Niflheim_system/Slurm_configuration/#ipmi-power-monitoring).

These two Slurm plugins would have to be configured in your installation as described in the links,
otherwise GPU and energy accounting will be absent from the reports.

### Managing jobs

* [jobqos](jobqos) Set Quality of Service (QOS) of jobs, or list jobs with the given QOS.
  With ``-l`` the jobs with the QOS given by ``-q`` (default ``normal``) are listed, optionally only in the partition given by ``-p``.
  Otherwise the jobs given are set to the QOS given by ``-q`` (default ``normal``), and their status is printed.
  The jobs may be given as separate arguments or as comma-separated lists.
  The jobid of a job array (the ``ArrayJobID``) sets the QOS of all the jobs of the array.
  ```
  jobqos -l [-q QOS] [-p partition]
  jobqos [-q QOS] job [jobs ...]
  ```

* [jobnice](jobnice) Add nice level to jobs, or list jobs with non-zero nice level.
  With ``-l`` the jobs with a non-zero nice value are listed, optionally only of the partition (``-p``) and user (``-u``).
  Otherwise the nice value given by ``-n`` (default -50000, which raises the priority) is set for the jobs given as arguments,
  for the jobs in a file (``-f``), or for all pending jobs of a user (``-u``), optionally only in a partition (``-p``).
  With ``-d`` (dry run) the jobs are only shown and nothing is changed.
  The ``bf_min_prio_reserve`` value of ``SchedulerParameters`` is printed, since the backfill scheduler
  only reserves resources for pending jobs with at least this priority.
  Requires the [joblist](joblist) script in the ``PATH``.
  ```
  jobnice -l [-p partition] [-u username]
  jobnice [-d] [-n nice-value] [-f jobfile | -u username [-p partition] | job [,jobs...]]
  ```

* [jobtimelimit](jobtimelimit) Update timelimit of job(s).
  The jobs may be given as separate arguments or as comma-separated lists, and their status is printed before and after the update.
  ```
  jobtimelimit -t timelimit job [jobs ...]
  ```

* [joblist](joblist) Handy utility for converting jobids to a comma-separated list when the input may be separated by spaces or in a multi-line file.
  The jobs in the file given by ``-f`` (one or more per line) are sorted with duplicates removed and appended to the jobs given as arguments.
  It exits with an error if the list contains anything but jobids (digits, ``_`` and commas), so that it can be used to check a job list,
  as in [jobnice](jobnice). For example, ``joblist -f jobs.txt 5`` may print ``5,111,333``.
  ```
  joblist [-f jobfile] job [[,]jobs ...]
  ```

### Administration

* [sbadjobs](sbadjobs) Print a warning about bad jobs hanging indefinitely in the queue.
  A bad job has one of the reasons in the ``REASONLIST`` variable of the script, such as ``JobHeldAdmin``, ``InvalidQOS``,
  ``PartitionTimeLimit`` or ``ReqNodeNotAvail``, but jobs waiting for a maintenance reservation are omitted.
  Nothing is printed if there are no bad jobs, so it may be run from ``crontab`` (see below).
  ```
  sbadjobs
  ```

* [notifybadjob](notifybadjob) Notify about or Kill a badly behaving job and send information mail to the user.
  The operator selects the reason from a numbered list (the ``REASONS`` in the script), which applies to all the jobs given.
  The mail contains the reason, the job information from ``scontrol``, for a started job the node status from [pestat](../pestat/)
  and the processes from [psjob](psjob.md), and the newest files in the job's working directory
  (or a warning if the directory contains very many files).
  With ``-k`` the job is also killed (``scancel``) and logged in ``/var/log/notifybadjob.log``.
  A numeric jobid which is the raw JobID of an array job (as in ``SLURM_JOB_ID``) means that array job (``jobid_arraytaskid``),
  so that only that job is killed, as with [psjob](psjob.md) and [showjob](showjob.md).
  Configure the mail addresses and URLs at the top of the script.
  ```
  notifybadjob [-k] jobid [jobid ...]
  ```

* [warn_maxjobs](warn_maxjobs) Issue warnings about the number of Slurm jobs approaching MaxJobCount.
  A warning is printed if the number of jobs in the queue exceeds 80% (the ``maxjobpercent`` variable in the script)
  of ``MaxJobCount`` in ``slurm.conf``, and otherwise nothing is printed, so it may be run from ``crontab`` (see below).

* [schedjobs](schedjobs) Stop or start job scheduling in ALL Slurm partitions.
  This sets the partitions' state to DOWN or UP (``scontrol update PartitionName=... State=...``),
  for example to prevent jobs from starting during a maintenance window (see the [Slurm FAQ](https://slurm.schedmd.com/faq.html#stop_sched)).
  In a DOWN partition jobs may still be submitted and running jobs continue, but no new jobs are started.
  With ``-p`` only the given partitions are changed. The state DOWN is reset when ``slurmctld`` is restarted.
  ```
  schedjobs [-p partition1[,partition2],...] down|up
  ```

* [sratelimit](sratelimit) Summarize the "RPC rate limit exceeded" lines in ``slurmctld.log``, with the number of lines per user
  (most lines first) and the first and last timestamps.
  This requires the RPC rate limiting ``rl_enable`` in ``SlurmctldParameters``
  (see [slurm.conf](https://slurm.schedmd.com/slurm.conf.html#OPT_rl_enable)), available from Slurm 23.02.
  The default log file is ``/var/log/slurm/slurmctld.log``, and ``-f`` selects another (also compressed with ``.gz``).
  With ``-v`` the last line of each user is printed with the command to print all of them.
  ```
  sratelimit [-f slurmctld-logfile] [-v]
  ```

Usage
-----

Copy these scripts to /usr/local/bin/.
If necessary configure the variables in the script.
See [jobmail](jobmail.md#installation) for the installation of ``jobeff``, ``jobarrayeff`` and ``jobmail``.

The ```warn_maxjobs``` and ```sbadjobs``` may be run regularly from crontab, for example:

```
5 * * * * /usr/local/bin/warn_maxjobs; /usr/local/bin/sbadjobs
```

The changes of the scripts are listed in the [CHANGELOG](CHANGELOG).
