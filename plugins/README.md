Job_submit plugin
=================

Read the documentation of Slurm [job submit plugins](https://slurm.schedmd.com/job_submit_plugins.html).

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
about building and enabling [job submit plugins](https://slurm.schedmd.com/job_submit_plugins.html).

The files
---------

* [job_submit.lua](job_submit.lua) The job submit plugin: the partitions and usage policies to configure,
  the checks of the submitted jobs (partitions, nodes, tasks, GPUs and memory), and the logging of bad jobs.
  **[Documentation](job_submit.md)**

* [test_job_submit.sh](test_job_submit.sh) Test the installed ``job_submit.lua`` by submitting held jobs with ``sbatch``
  and checking whether they are accepted or rejected as expected.
  **[Documentation](test_job_submit.md)**
  ```
  test_job_submit.sh [-l] [-i] [-v] [-f job_submit.lua] [-h]
  ```
