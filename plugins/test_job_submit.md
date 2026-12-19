# Testing the plugin

The [test_job_submit.sh](test_job_submit.sh) script tests the installed ```job_submit.lua``` by submitting jobs with ```sbatch```
and checking whether they are accepted or rejected as expected.

Back to the [Job_submit plugin](README.md). See also [job_submit.lua](job_submit.md).

## Usage

All jobs are submitted with ```--hold``` so they never run, and they are cancelled when the script exits.
Run the script as a normal user, since ```job_submit.lua``` does not check jobs submitted by root:
```
./test_job_submit.sh        # Run all batch job tests
./test_job_submit.sh -l     # Only list the partitions and check them against job_submit.lua (no jobs are submitted)
./test_job_submit.sh -i     # Also test interactive jobs with salloc/srun (may allocate nodes briefly)
./test_job_submit.sh -v     # Verbose: show the plugin's messages for every test
./test_job_submit.sh -f file  # The job_submit.lua file with the partitions table
./test_job_submit.sh -h     # Help
```

## How it works

* The partition names are taken from ```scontrol show partitions``` and matched against the patterns
  in the ```partitions``` table of ```job_submit.lua``` (next to the script, or ```/etc/slurm/job_submit.lua```, or ```-f file```).
  The ```-l``` option also verifies that every partition is listed in the table,
  and that ```numcores``` and ```num_gpus``` match the nodes reported by ```sinfo```.
* For each kind of test the script selects a partition which is UP and usable by your account
  (```AllowAccounts``` is hierarchical, so a parent account includes its subaccounts).
  The choices may be overridden by environment variables, for example:
  ```
  ACCOUNT=camdvip P_GPU=a100el9 ./test_job_submit.sh
  ```
  Variables: ```ACCOUNT P_CPU P_WHOLE P_BIG P_BIGMEM P_GPU P_GPU2 GPU_TYPE P_SMALLMEM P_SMALLMEM_BIG MAX_MEM_PER_GPU BIGMEM_PATTERN BIGMEM_MIN_MEM INTERACTIVE_MAX_TIME```.
  ```P_SMALLMEM```, ```P_SMALLMEM_BIG``` and ```MAX_MEM_PER_GPU``` default to ```small_mem_partition```, ```big_mem_partition```
  and ```max_mem_per_gpu``` in ```job_submit.lua```.
  Tests are skipped if no suitable partition is available.
* Each test is numbered as ```[N]```, and its job name is ```test_job_submit_N```.
  Every rejected job logs an **expected** ```BAD:``` line in ```slurmctld.log``` with this job name, for example:
  ```
  lua: slurm_job_submit: user aaaa(UID=245729) account=camdvip job_name=test_job_submit_40 BAD: argc=12 is too large
  ```
  If ```slurmctld.log``` is readable, the script prints the ```BAD:``` line of each rejected test,
  otherwise it prints the ```grep``` command to run on the slurmctld server.
* The script exits with status 0 only if all tests passed.
