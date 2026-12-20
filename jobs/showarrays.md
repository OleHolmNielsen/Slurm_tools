# showarrays

[showarrays](showarrays) lists the job arrays in the queue (not the jobs which are not array jobs), one line per array
with the number of its jobs running, pending and in other states.

Back to the [list of job scripts](README.md).

## Usage

```
showarrays [-h | -l | -s | -u [user] | -a [account]] [squeue-options]
```

* With ``-l`` the array jobs are listed as by ``squeue``, the pending jobs of an array as a range
  such as ``1234_[5-30]``. The JOBID column is as wide as the longest job ID, so long ranges are not truncated.
* With ``-s`` the arrays are sorted by the number of pending jobs (the most first).
* With ``-u`` only your own job arrays are listed, and with ``-u user`` those of that user.
* With ``-a`` only the job arrays of your default account are listed, and with ``-a account`` those of that account.
* Other options such as ``-p partition`` are given to ``squeue`` (the ``squeue`` option ``-a`` is available as ``--all``).

## Example

```
ArrayJobID  User   Account   Partition  Running  Pending  Other   Total  JobName
11490012    user1  account1  xeon40el9       38      335      0     373  relabel
11499228    user2  account1  xeon40el9       50        6      0      56  ir_data
Total                                        88      341      0     429  2 job arrays
```

With ``-l``:

```
               JOBID PARTITION       USER    ACCOUNT    STATE       TIME  NODES NODELIST(REASON)
         11490012_64 xeon40el9      user1   account1  RUNNING    8:04:31      1 x001
         11490012_63 xeon40el9      user1   account1  RUNNING    7:58:12      1 x002
11490012_[65-399%40] xeon40el9      user1   account1  PENDING       0:00      1 (JobArrayTaskLimit)
         11499228_50 xeon40el9      user2   account1  RUNNING      35:52      1 x003
 11499228_[51-56%50] xeon40el9      user2   account1  PENDING       0:00      1 (JobArrayTaskLimit)
```

## The squeue output fields

``showarrays`` uses the ``squeue -O`` (``--Format``) field names, which are easier to read than the letters of ``squeue -o``.
The job ID of ``-o %i`` (``1234_5``, or ``1234_[5-30]`` for pending jobs) is the ``-O`` field ``JobArrayID``,
although the ``squeue`` man page describes ``JobArrayID`` as the base job ID of the array
(that is the field ``ArrayJobID``, which is ``-o %F``).
This has been reported in SchedMD [ticket 26240](https://support.schedmd.com/show_bug.cgi?id=26240).
