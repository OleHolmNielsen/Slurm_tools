# Slurm tools

This project is licensed under the GNU General Public License v3.0.
The DOI link to these tools is https://doi.org/10.5281/zenodo.15261429

These [Slurm](https://slurm.schedmd.com/overview.html)
tools have been developed for management and monitoring of our cluster:

* [pestat](pestat/): Print Slurm nodes status with 1 line per node including job info.
* [slurmreportmonth](slurmreportmonth/): Generate monthly accounting statistics from Slurm using the sreport command.
* [slurmacct](slurmacct/): Generate accounting statistics from Slurm as an alternative to the sreport command.
* [showuserjobs](showuserjobs/): Print the current node status and batch jobs status broken down into userids.
* [showuserlimits](showuserlimits/): Print Slurm resource user limits and usage.
* [showpartitions](partitions/): Print a Slurm cluster partition status overview with 1 line per partition, and other tools.
* [slurmibtopology](slurmibtopology/): Infiniband topology tool for Slurm.
* [triggers](triggers/): Slurm triggers scripts.
* [nodes](nodes/): Scripts for managing nodes.
* [jobs](jobs/): Scripts for managing jobs.
* [slurmaccounts](slurmaccounts/): Scripts for managing Slurm accounts and users.
* [power_save](power_save/): Scripts for managing power saving of nodes.
* [plugins](plugins/): Slurm plugins for job_submit.
* [InfiniBand](InfiniBand/): Tools for managing InfiniBand and Omni-Path network fabrics.
* [bash-completion](bash-completion/): Command completions for our Slurm tools.
* [database](database/): Slurm database dump backup scripts.
* [SSH](SSH/): Create SSH keys for passwordless logins between the cluster nodes.
* [cloud](cloud/): Older scripts for cloud nodes, superseded by [power_save](power_save/).

Slurm deployment HOWTO
----------------------

Our [Slurm HOWTO guide](https://wiki.fysik.dtu.dk/Niflheim_system/SLURM) for setting up a Slurm installation.
The guide is based on EL8 and EL9 Linux (RHEL and clones such as Rocky or Alma Linux),
but much of the information should be relevant on other Linux distributions as well.

Download
--------

Use the above ```Code``` button to clone or download the project,
or go to the individual tool page,
click on the desired file, and then click the ```Raw``` button
to get a link which you can use for download.

Installation
------------

The [Makefile](Makefile) installs the most commonly used tools (as root):

* ```make install```: Install the user tools in ```/usr/local/bin/```.
* ```make install_admintools```: Install the administrator tools in ```/usr/local/sbin/```.
* ```make all```: Install both, and the [command completions](bash-completion/) in ```/etc/profile.d/```.

Existing files are not replaced (```cp --no-clobber```),
so remove an old version of a tool before installing a new one.
Other scripts, for example the [triggers](triggers/) and [power_save](power_save/) scripts,
must be installed as described in their README files.
