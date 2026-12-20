# jobacctstats

The [jobacctstats](jobacctstats) tool prints information for all jobs using Slurm sacct accounting records.
One line per job is printed,
and this may be used as input to other tools which produce Slurm statistics.
The output is a Tab-separated .csv file.

Back to the [Slurm accounting report tools](README.md).

## Usage

```
Usage: jobacctstats [-s Start_time -e End_time | -c | -w | -m monthyear] [-p partition(s)] [-r report-prefix] [-h]
where:
	-s Start_time [last month]: Starting time of accounting period.
	-e End_time [last month]: End time of accounting period.
	-c: Current month
	-w: Last week
	-m monthyear: Select month and year (like "november2019")
	-p partition(s): Select only Slurm partion <partition>[,partition2,...]
	-r: Report name prefix
	-h: Print this help information

The Start_time and End_time values specify the date/time interval of
job completion/termination (see "man sacct").

Hint: Specify Start/End time as MMDD (Month and Date)
```

## The report

The report is written to the file ``<report-prefix>_<period>.csv``.
The default prefix is ``/tmp/job_report``, which may be changed with ``-r``.
The period in the file name is ``YYYY_MM`` for the default period (last month), for example ``2026_11``,
``YYYY_Monthname`` with ``-m`` (for example ``2026_November``), ``Current_month`` with ``-c``, ``Last_week`` with ``-w``,
and ``<Start_time>_<End_time>`` with ``-s`` and ``-e``.

The jobs are read with a single ``sacct -X -a`` call (one record per job, without the job steps),
so the jobs of all users are included if the Slurm database shows them to you.
Only jobs that have ended in the states CANCELLED, COMPLETED, FAILED, TIMEOUT, PREEMPTED or OUT_OF_MEMORY are included,
and jobs that were allocated no CPUs, never started, or ran for less than 10 seconds are skipped (as failed jobs).
Normal users may only be allowed to query a limited period at a time (``MaxQueryTimeRange`` in ``slurmdbd.conf``).

The columns of the report are:

* ``JobID``: The raw JobID (the sacct field ``JobIDRaw``), which is unique for each job.
  For example, the jobs of a job array (``1234_5``) each have their own raw JobID.
  [showjob](../jobs/showjob.md) and [jobeff](../jobs/jobeff.md) accept a raw JobID and show the job as ``1234_5``.
* ``user``: The user name.
* ``Ncpus``: The number of CPUs allocated to the job (``AllocCPUS``).
* ``Wallhrs``: The wall-clock time of the job in hours, from its start to its end time.
* ``Nodes``: The number of nodes allocated to the job (``AllocNodes``).
* ``Ngpus``: The number of GPUs allocated to the job (``gres/gpu`` in ``AllocTRES``).
  This requires ``AccountingStorageTRES=gres/gpu`` in ``slurm.conf``, otherwise it is 0.

## Example

The output contains 1 line per job like in this example:

```
JobID   user    Ncpus   Wallhrs Nodes   Ngpus
4110745 user001 8       123.993 1       1
4111047 user001 8       95.720  1       1
...
```
