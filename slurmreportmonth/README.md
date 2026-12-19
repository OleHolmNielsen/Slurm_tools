Slurm monthly accounting report tool
------------------------------------

The [slurmreportmonth](slurmreportmonth) script generates monthly accounting statistics from Slurm using the ```sreport``` command.
The script calculates last month's dates by default.

Specific accounts and start/end dates may be specified.
In addition, the report may be E-mailed and/or copied to some report directory (for example, on a web server).

Usage
-----

```
Usage: slurmreportmonth [-m|-c|-y|-Y|-w] [-a accountlist] [-s startdate -e enddate] [-r report-directory]
where:
        -m: Send report by E-mail to $SUBSCRIBERS
        -a: Select an account (or list of accounts)
        -s -e: Select Start and End dates of the report
        -c: Select current month from the 1st until today
        -y: Select current year from January 1st until today
        -Y: Select last year 
        -w: Select the last week
        -r: Copy the report to a specified directory as well
```

Date format: MMDD (Month-Day)

The report is written to the file ``/tmp/Slurm_report.<period>``,
or ``/tmp/Slurm_report_<account>.<period>`` when an account is selected with ``-a``.
The option ``-r`` copies the report to another directory as well.

The option ``-m`` sends the report by E-mail to ``$SUBSCRIBERS`` (default: ``root@localhost``).
Set the recipients in the script, or as an environment variable, for example:
```
SUBSCRIBERS=admin@example.org slurmreportmonth -m
```
