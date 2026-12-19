# job_submit.lua

The [job_submit.lua](job_submit.lua) plugin checks the jobs submitted to Slurm against the partitions and usage policies of the cluster.

Back to the [Job_submit plugin](README.md). See also [Testing the plugin](test_job_submit.md).

## Configuration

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
* A special case for a GPU partition with nodes of different memory sizes (see the GPU memory below):
  ```
  small_mem_partition="sm3090el9"
  big_mem_partition="sm3090el9_768"
  max_mem_per_gpu=40*1024
  ```

## The checks

* Jobs may request multiple partitions (```-p a,b,c```), and **each** of the requested partitions is checked.
* If a job does not specify the number of nodes (```-N```), the number of nodes is calculated as
  ```ceil(num_tasks * cpus_per_task / numcores)``` from the ```partitions``` table.
  If the requested partitions would need different numbers of nodes, the job is rejected and the user must specify ```-N```.
  If the number of tasks is unknown, ```default_nodes``` is used.
* GPU usage: Jobs in GPU partitions (```num_gpus > 0```) must request 1 or more GPUs,
  and jobs in CPU partitions (```num_gpus = 0```) must not request any GPUs.
  GPUs may be requested by any of ```--gres=gpu:N```, ```--gpus```, ```--gpus-per-node```, ```--gpus-per-socket``` or ```--gpus-per-task```,
  which are available as the ```job_desc``` fields ```tres_per_node```, ```tres_per_job```, ```tres_per_socket``` and ```tres_per_task```.
* GPU memory: In the partition ```small_mem_partition```, where some nodes have only 192 GB of RAM,
  a job may request at most ```max_mem_per_gpu``` (40 GB) per GPU with ```--mem```.
  Jobs which need more memory are told to use the partition ```big_mem_partition``` (nodes with 768 GB RAM) instead.
  Changing the memory of a job in a GPU partition with ```scontrol update``` is rejected.
* Memory: ```--mem=0```, ```--mem-per-cpu=0``` and ```--mem-per-gpu=0``` are not allowed.
  Note that there is no ```job_desc.min_mem_per_gpu``` field, ```--mem-per-gpu``` is found in ```job_desc.mem_per_tres```.

## Logging and messages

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
* For the list of available Lua ```slurm.*``` fields check the job_desc variable in the source file
  ```src/plugins/job_submit/lua/job_submit_lua.c```.

## Slurm error numbers

Error numbers are defined in the source file ```slurm/slurm_errno.h``` as well as ```/usr/include/slurm/slurm_errno.h```.
Prior to Slurm 23.02 we had to define error symbols manually, see [ticket 14500](https://support.schedmd.com/show_bug.cgi?id=14500),
and only a few selected symbols ESLURM_* are exposed to the Lua script.
