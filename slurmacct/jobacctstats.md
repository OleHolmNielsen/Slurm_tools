# jobacctstats

The [jobacctstats](jobacctstats) tool prints information for all jobs using Slurm sacct accounting records.
One line per jobs is printed,
and this may be used as input to other tools which produce Slurm statistics.
The output is a Tab-separated .csv file.

Back to the [Slurm accounting report tools](README.md).

## Usage

```
Usage: jobacctstats [-s Start_time -e End_time | -c | -w | -m monthyear] [-p partition(s)] [-r report-prefix] [-n] [-h]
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

## Example

The output contains 1 line per job like in this example:

```
JobID   user    Ncpus   Wallhrs Nodes   Ngpus
4110745 user001 8       123.993 1       1
4111047 user001 8       95.720  1       1
...
```

The JobID is the raw JobID (the sacct field ``JobIDRaw``), which is unique for each job.
For example, the jobs of a job array (``1234_5``) each have their own raw JobID.
[showjob](../jobs/showjob.md) and [jobeff](../jobs/jobeff.md) accept a raw JobID and show the job as ``1234_5``.
