# slurmacct

The [slurmacct](slurmacct) tool generates a report of the top users and Slurm accounts
for a selected period, partition, user or account.

Back to the [Slurm accounting report tools](README.md).

## Description

The [slurmacct](slurmacct) tool generates a report of the CPU usage of the users (by default),
or with ``-T`` the GPU usage, or with ``-N`` the node usage.
With ``-G`` the usage is summed per Slurm account instead of per user, and with ``-P`` per parent account.

The accounting period may be selected with specific start and end dates (``-s`` and ``-e``).
The default period is the last full month.
Other periods are the current month until today (``-c``), the current year until today (``-y``),
the last week (``-w``), a given month (``-m``), and a given year (``-Y``).

The jobs may be selected by compute node partition(s) (``-p``), user (``-u``), Slurm account (``-a``),
or a string in the job's working directory (``-W``).
The options ``-u`` and ``-a`` cannot be combined with ``-G`` or ``-P``.

Output lines are sorted in order of decreasing usage, so it's easy to identify top users and accounts.

The [sreport](https://slurm.schedmd.com/sreport.html) command can show a top user report:
```
sreport user top start=0101 end=0110 TopCount=50 -t hourper --tres=cpu,gpu
```
but there are some advantages of [slurmacct](slurmacct)  over the
[sreport](https://slurm.schedmd.com/sreport.html) command:

* Partition specific accounting is possible.
* Average CPU count (job parallelism) is printed.
* Average waiting time in the queue is printed (answer to "My jobs wait for too long").
* User full name is printed (useful to managers).

## Usage

The list of command options are:
```
Usage: slurmacct [-C|-T|-N] [-s Start_time -e End_time | -c | -y | -w | -m monthyear | -Y yyyy ] 
         [-p partition(s)] [-u username] [-a account] [-G | -P ] [-W workdir] [-r report-prefix]
         [-n] [-h]
where:
        -C: Print CPU usage (Default option)
        -T: Print Trackable resource (TRES) GPU usage in stead of CPU usage
        -N: Print NODE usage in stead of CPU usage
        -s Start_time [last month]: Starting time of accounting period.
        -e End_time [last month]: End time of accounting period.
        -c: Current month
        -y: Current year
        -w: Last week
        -m monthyear: Select month and year (like "november2019")
        -Y yyyy: Select the entire year yyyy (like "2025")
        -p partition(s): Select only Slurm partion <partition>[,partition2,...]
        -u username: Print only user <username> 
        -a account: Print only jobs in Slurm account <account>
        -g account: Deprecated alias for -a
        -G: Print only accountwise summed accounting data
        -P: Print only Parent account summed accounting data
        -W directory: Print only jobs with this string in the job WorkDir
        -r: Report name prefix
        -n: No header information is printed (append to existing report)
        -h: Print this help information
```

The ```Start_time``` and ```End_time``` values select the date/time interval of
job completion/termination (see ```man sacct```).
Hint: Specify ```Start_time``` and ```End_time``` as ```MMDD``` (Month and Date).

## The report

The report is written to the file ``<report-prefix><period>``.
The default prefix is ``/tmp/Slurm_report_acct_``, which may be changed with ``-r``.
The period in the file name is ``Monthname_YYYY`` for the default period (last month) and with ``-m``,
for example ``November_2026``, ``Current_month`` with ``-c``, ``Current_year`` with ``-y``, ``Last_week`` with ``-w``,
and ``<Start_time>_<End_time>`` with ``-s`` and ``-e`` and with ``-Y``.
An existing report file is overwritten. With ``-n`` the header (see below) is omitted
and the report is appended to the file, so that several reports may be collected in one file.
The report file is only written if all the Slurm database commands succeed.

The report starts with the cluster utilization in the period from ``sreport cluster utilization`` (omitted with ``-n``),
followed by a table with one line per user and account (a user who ran jobs in several accounts has a line for each),
or with ``-G`` and ``-P`` one line per account. The columns are:

* ``Username`` and ``Account(parent)``: The user name, and the Slurm account with its parent account in parentheses.
* ``#jobs``: The number of jobs.
* ``Wallclock cpus-hrs``: The CPU-hours (``gpus-hrs`` with ``-T``, ``nodes-hrs`` with ``-N``):
  the number of allocated CPUs (GPUs, nodes) times the wall-clock time of each job, summed over the jobs.
* ``Percent``: The percentage of the usage of all jobs in the period.
* ``Energy kWh``: The energy consumed by the jobs (the sacct field ``ConsumedEnergyRaw``), if Slurm measures it.
  Slurm measures the energy of entire nodes, so if several jobs shared a node, its energy is counted for each of the jobs.
  Invalid values of more than 20 kW per node (due to former Slurm bugs) are discarded.
* ``Average #cpus``: The average job parallelism: the usage divided by the wall-clock time.
* ``Average q-hours``: The average time in hours that the jobs waited in the queue, from the time they became eligible until they started.
* ``Full name``: The user's full name from the passwd GECOS field.

The ``TOTAL`` line sums all the jobs in the period (in the selected partitions, user or account), with the number of users.
With ``-W`` it also includes the jobs which are not listed because their working directory does not match.

The jobs are read with a single ``sacct -X`` call (one record per job, without the job steps).
Only jobs which ended in the period in the states CANCELLED, REQUEUED, COMPLETED, FAILED, TIMEOUT, PREEMPTED or OUT_OF_MEMORY
are included. Jobs with zero elapsed time are skipped, and with ``-T`` the jobs without GPUs.
The GPUs are read from the ``gres/gpu`` entry of the sacct field ``AllocTRES``, which requires ``AccountingStorageTRES=gres/gpu`` in ``slurm.conf``.

The parent accounts are read from the file ``/etc/slurm/accounts.conf`` (the ``PARENTFILE`` variable in ``slurmacct``),
which may be generated by the [slurmaccounts2conf](../slurmaccounts/slurmaccounts.md#slurmaccounts2conf-tool) tool.
If the file is missing, a warning is printed and the parent accounts are empty, and ``-P`` cannot be used.

The report includes the jobs of all users only if the Slurm database shows them to you
(see ``PrivateData`` in ``slurmdbd.conf``).
If ``sacct`` finds no jobs at all although ``sreport`` shows that the cluster was in use, a warning about this is printed.
Normal users may also be limited in how long a period they can query at a time (``MaxQueryTimeRange`` in ``slurmdbd.conf``).

## Example

```
$ slurmacct -s 1201 -e 1231 -p xeon40el8
 - Start date 1201
 - End date 1231
 - Print only accounting in Slurm partition xeon40el8
 - Print CPU usage (default option)
Report generated to file /tmp/Slurm_report_acct_1201_1231
```

<details>
<summary>The generated report file (click to open)</summary>

```
CPU usage report by USERS

 - Partition(s) selected: xeon40el8

Usage sorted by top users:
                                             Wallclock           Energy Average Average
    Username      Account(parent)    #jobs   cpus-hrs   Percent    kWh   #cpus  q-hours    Full name
    --------      ---------------  ------- -----------  ------- ------- ------- -------  ---------
       TOTAL                (All)    22812   7597623.0   100.00   89757   52.82   17.39  Number of users: 81
       user1        camdvip(camd)      402    792609.3    10.43   10181  120.00  347.77  Fullname 1
       user2    ecsvip(batteries)     1689    774121.1    10.19    8713   40.00   17.57  Fullname 2
       user3    ecsvip(batteries)      388    618520.5     8.14    6742   40.00  100.74  Fullname 3
  ...
```

</details>
