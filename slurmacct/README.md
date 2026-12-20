Slurm accounting report tools
-----------------------------

Generate top user and Slurm account accounting statistics reports from Slurm
as a supplement to the [sreport](https://slurm.schedmd.com/sreport.html) command,
allowing much more flexibility in the reports.

The tools are:

* [slurmacct](slurmacct) Generate a report of the top users and Slurm accounts, sorted by decreasing usage,
  for a selected period, partition, user or account, with the average job parallelism, waiting time and the users' full names.
  The report shows the CPU usage (default), the GPU usage (``-T``) or the node usage (``-N``),
  per user, or summed per account (``-G``) or per parent account (``-P``).
  **[Documentation](slurmacct.md)**
  ```
  slurmacct [-C|-T|-N] [-s Start_time -e End_time | -c | -y | -w | -m monthyear | -Y yyyy ]
            [-p partition(s)] [-u username] [-a account] [-G | -P ] [-W workdir] [-r report-prefix]
            [-n] [-h]
  ```

* [topreports](topreports) Generate the ``slurmacct`` reports for the configured partitions and periods,
  for example daily from ``crontab``.
  The default periods are last month, the current month, the last week and the current year.
  For each period a report file is made for ALL partitions and for each configured group of partitions,
  with the CPU usage per parent account, account and user, and for partition groups with GPUs also the GPU usage.
  **[Documentation](topreports.md)**
  ```
  topreports [-m monthyear | -Y yyyy] [-r report-prefix] [-h]
  ```

* [jobacctstats](jobacctstats) Print one line per job from the Slurm accounting records, as a Tab-separated .csv file
  for other statistics tools. Each job is identified by its raw JobID (``JobIDRaw``), which is unique also for the jobs of a job array.
  The columns are the JobID, user, number of CPUs, wall-clock hours, number of nodes and number of GPUs.
  The default period is last month, and the report is written to ``/tmp/job_report_<period>.csv`` (the prefix may be changed with ``-r``).
  **[Documentation](jobacctstats.md)**
  ```
  jobacctstats [-s Start_time -e End_time | -c | -w | -m monthyear] [-p partition(s)]
               [-r report-prefix] [-h]
  ```
