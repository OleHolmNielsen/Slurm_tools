# slurmacct

The [slurmacct](slurmacct) tool generates a report of the top users and Slurm accounts
for a selected period, partition, user or account.

Back to the [Slurm accounting report tools](README.md).

## Description

The [slurmacct](slurmacct) tool generates a report where
specific start and end Time/Date for the report may be selected.
The default period is the last full month.
The ```-c``` option selects the current month until today, and ```-w``` selects the last week.

A specific user, a Slurm account, or compute node partition may be selected.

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
