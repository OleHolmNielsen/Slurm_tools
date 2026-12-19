# showarrays

[showarrays](showarrays) lists the job arrays in the queue (not the jobs which are not array jobs), one line per array
with the number of its jobs running, pending and in other states.

Back to the [list of job scripts](README.md).

## Usage

```
showarrays [-h | -l | -s | -u [user] | -a [account]] [squeue-options]
```

* With ``-l`` the array jobs are listed as by ``squeue``.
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
