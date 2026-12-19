# jobmail

[jobmail](jobmail) is a Slurm ``MailProg`` which adds a [jobeff](jobeff.md) job efficiency report
to the E-mail notifications from ``slurmctld`` when a job has ended,
and a [jobarrayeff](jobarrayeff.md) report to the summary mail of a job array.

Back to the [list of job scripts](README.md).

## Installation

Copy the scripts to the ``/usr/local/bin/`` folder:
```
chmod +x jobeff jobarrayeff jobmail
cp jobeff jobarrayeff /usr/local/bin/	# All nodes, including the slurmctld server (used by jobmail)
cp jobmail /usr/local/bin/	# Only the slurmctld server
```
Configure [MailProg](https://slurm.schedmd.com/slurm.conf.html#OPT_MailProg) in  ``slurm.conf``:
```
MailProg=/usr/local/bin/jobmail
```
and reconfigure Slurm with ``scontrol reconfigure``.

## How it works

``slurmctld`` calls the ``MailProg`` as ``<MailProg> -s "<subject>" <recipient>``
for the job events requested by the user with ``sbatch --mail-type``.
The ``jobmail`` script sends the mail with ``/bin/mail``.
When the job has ended (the subject contains an ending state such as COMPLETED, FAILED or TIMEOUT),
``jobmail`` waits a few seconds (``JOB_COMPLETION_TIME``) for the accounting data to be committed to ``slurmdbd``,
and then puts the ``jobeff`` report of the job (or array task) in the mail body.
Other mails, such as job start notifications, are sent without a report.

For a job array, ``slurmctld`` sends a single summary mail when all jobs of the array have ended
(the subject contains ``Slurm Array Summary Job_id=<arrayid>_*``),
unless the user asks for mails about each array job with ``sbatch --mail-type=ARRAY_TASKS``.
The summary mail contains the ``jobarrayeff`` report of all the jobs of the array.
If the array has more than 50 jobs (``MAX_ARRAY_LINES``), the table of the jobs is omitted (``jobarrayeff -m 50``)
to keep the mail short, and only the summary over all jobs is printed, with a hint to run ``jobarrayeff`` for the full report.
