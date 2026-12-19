Slurm accounting report tools
-----------------------------

Generate top user and Slurm account accounting statistics reports from Slurm
as a supplement to the [sreport](https://slurm.schedmd.com/sreport.html) command,
allowing much more flexibility in the reports.

The tools are:

* [slurmacct](slurmacct) Generate a report of the top users and Slurm accounts, sorted by decreasing usage,
  for a selected period, partition, user or account, with the average job parallelism, waiting time and the users' full names:
  ```slurmacct [-C|-T|-N] [-s Start_time -e End_time | -c | -y | -w | -m monthyear | -Y yyyy ] [-p partition(s)] [-u username] [-a account] [-G | -P ] [-W workdir] [-r report-prefix] [-n] [-h]```.
  **[Documentation](slurmacct.md)**

* [topreports](topreports) Generate the ``slurmacct`` reports for the configured partitions and periods,
  for example daily from ``crontab``: ```topreports [-m monthyear | -Y yyyy] [-r report-prefix] [-h]```.
  **[Documentation](topreports.md)**

* [jobacctstats](jobacctstats) Print one line per job from the Slurm accounting records, as a Tab-separated .csv file
  for other statistics tools:
  ```jobacctstats [-s Start_time -e End_time | -c | -w | -m monthyear] [-p partition(s)] [-r report-prefix] [-n] [-h]```.
  **[Documentation](jobacctstats.md)**
