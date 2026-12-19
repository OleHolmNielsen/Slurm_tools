Job_submit plugin
=================

Read the documentation of Slurm [job submit plugins]( https://slurm.schedmd.com/job_submit_plugins.html).

The present ```job_submit.lua``` script can be copied to the ```/etc/slurm/``` directory.
The script is structured as a number of self-contained sub-functions that perform very specific tasks.
The functions ```slurm_job_submit()``` and ```slurm_job_modify()``` are called by ```slurmctld```,
and these functions simply loop over the desired sub-functions in the present script:
```
functionlist = { check_arg_list, forbid_reserved_name, check_partition_unspecified, check_partition_name,
	check_interactive_job, check_big_memory,
	check_num_nodes, check_num_tasks, forbid_memory_eq_0, check_cpus_tasks, check_gpus }
```

The script is written for Lua 5.3.4 (as used on our ```slurmctld``` server) and also works with Lua 5.4.
Check the syntax with ```luac -p job_submit.lua``` before installing it.

See the [Niflheim Wiki page on job submit plugins](https://wiki.fysik.dtu.dk/Niflheim_system/Slurm_configuration/#job-submit-plugins)
about building and enabling [job submit plugins]( https://slurm.schedmd.com/job_submit_plugins.html).

Notes about the plugin
----------------------

* Some variables in the script should be adjusted for your cluster setup:
  ```
  partitions=...
  default_partition=...
  default_nodes=1
  default_tasks=1
  interactive_max_time=240
  ```
* Define your partitions and usage policies:
  ```
  { partition="xeon24", numcores=24, entirenode=1, num_gpus=0 }
  ```
  where the variables mean:

  - ```partition``` name: a **substring** which begins the name.   
    Multiple partitions can be lumped together, for example, xeon24, xeon24_512, xeon24_1024 as ```xeon24```.
  - ```numcores```: number of CPU cores in each node in the partition.
  - ```num_gpus```: number of gpus in each node in the partition.
  - ```entirenode```: **A site policy:** 1 if jobs **must** be submitted for entire nodes, 0 otherwise.   
    Obviously such policies will have to be configured for each site.
* Jobs may request multiple partitions (```-p a,b,c```), and **each** of the requested partitions is checked.
* If a job does not specify the number of nodes (```-N```), the number of nodes is calculated as
  ```ceil(num_tasks * cpus_per_task / numcores)``` from the ```partitions``` table.
  If the requested partitions would need different numbers of nodes, the job is rejected and the user must specify ```-N```.
  If the number of tasks is unknown, ```default_nodes``` is used.
* GPU usage: Jobs in GPU partitions (```num_gpus > 0```) must request 1 or more GPUs,
  and jobs in CPU partitions (```num_gpus = 0```) must not request any GPUs.
  GPUs may be requested by any of ```--gres=gpu:N```, ```--gpus```, ```--gpus-per-node```, ```--gpus-per-socket``` or ```--gpus-per-task```,
  which are available as the ```job_desc``` fields ```tres_per_node```, ```tres_per_job```, ```tres_per_socket``` and ```tres_per_task```.
* GPU memory policy: Jobs in GPU partitions may **not** request memory with ```--mem```, ```--mem-per-cpu``` or ```--mem-per-gpu```,
  because a large memory request (such as ```--mem=80GB``` on a node with 192 GB RAM and 10 GPUs) blocks other jobs from using the remaining GPUs.
  Jobs must request CPUs (```-n```, ```-c```) and GPUs instead, and memory is allocated in proportion
  by the partition's ```DefMemPerCPU``` or ```DefMemPerGPU``` in ```slurm.conf```.
  Changing ```MinMemoryNode``` or ```MinMemoryCPU``` of a GPU job with ```scontrol update``` is also rejected.
* Memory: ```--mem=0```, ```--mem-per-cpu=0``` and ```--mem-per-gpu=0``` are not allowed.
  Note that there is no ```job_desc.min_mem_per_gpu``` field, ```--mem-per-gpu``` is found in ```job_desc.mem_per_tres```.
* The ```slurm.log_info()``` function logs to the ```slurmctld.log```.   
  We log the ```BAD:``` "badstring" to identify bad job submissions, example outputs may be:
  ```
  $ grep BAD: /var/log/slurm/slurmctld.log
  lua: slurm_job_submit: user aaaa(UID=245729) job_name=job_0.4 BAD: Invalid partition xeon8 specified
  lua: slurm_job_submit: user bbbb(UID=226995) job_name=x16_old for 1 nodes in partition xeon24 BAD: num_tasks=4 cpus_per_task=1
  lua: slurm_job_submit: user bbbb(UID=226995) job_name=x16_inner_B_3_outer_B_0 for 1 nodes in partition xeon24 BAD: num_tasks=4 cpus_per_task=1
  lua: slurm_job_submit: user cccc(UID=288886) job_name=F_desp_cadena BAD: Invalid partition xeon25 specified
  lua: slurm_job_submit: user dddd(UID=216593) job_name=gpaw BAD: Invalid partition pluto specified
  ```
* The ```slurm.log_user()``` function prints an error message to the user's terminal.
  This didn't work in the ```slurm_job_modify()``` function prior to Slurm 23.02,
  see [ticket 14539](https://support.schedmd.com/show_bug.cgi?id=14539).
* Slurm Error numbers are defined in the source file ```slurm/slurm_errno.h``` as well as ```/usr/include/slurm/slurm_errno.h```.
* For the list of available Lua ```slurm.*``` fields check the job_desc variable in the source file
  ```src/plugins/job_submit/lua/job_submit_lua.c```.

Testing the plugin
------------------

The ```test_job_submit.sh``` script tests the installed ```job_submit.lua``` by submitting jobs with ```sbatch```
and checking whether they are accepted or rejected as expected.
All jobs are submitted with ```--hold``` so they never run, and they are cancelled when the script exits.
Run the script as a normal user, since ```job_submit.lua``` does not check jobs submitted by root:
```
./test_job_submit.sh        # Run all batch job tests
./test_job_submit.sh -l     # Only list the partitions and check them against job_submit.lua (no jobs are submitted)
./test_job_submit.sh -i     # Also test interactive jobs with salloc/srun (may allocate nodes briefly)
./test_job_submit.sh -v     # Verbose: show the plugin's messages for every test
./test_job_submit.sh -h     # Help
```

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
  Variables: ```ACCOUNT P_CPU P_WHOLE P_BIG P_BIGMEM P_GPU P_GPU2 GPU_TYPE BIGMEM_PATTERN BIGMEM_MIN_MEM INTERACTIVE_MAX_TIME```.
  Tests are skipped if no suitable partition is available.
* Each test is numbered as ```[N]```, and its job name is ```test_job_submit_N```.
  Every rejected job logs an **expected** ```BAD:``` line in ```slurmctld.log``` with this job name, for example:
  ```
  lua: slurm_job_submit: user aaaa(UID=245729) account=camdvip job_name=test_job_submit_40 BAD: argc=12 is too large
  ```
  If ```slurmctld.log``` is readable, the script prints the ```BAD:``` line of each rejected test,
  otherwise it prints the ```grep``` command to run on the slurmctld server.
* The script exits with status 0 only if all tests passed.

Slurm error numbers
---------------------

Error numbers are defined in the source file ```/usr/include/slurm/slurm_errno.h```.
Prior to Slurm 23.02 we had to define error symbols manually, see [ticket 14500](https://support.schedmd.com/show_bug.cgi?id=14500),
and only a few selected symbols ESLURM_* are exposed to the Lua script.
