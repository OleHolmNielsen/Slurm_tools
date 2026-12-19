Slurm node scripts
------------------

Some convenient scripts for working with (lists of) nodes:

* [shownode](shownode) Show status, jobs, events, reservations for a list of nodes.
  **Recommended** as an easy way to print all relevant information about a node-list.

* [shownodetimes](shownodetimes) Show node ```BootTime, State```, etc.

* [sdrain](sdrain) Drain a node-list.

* [sresume](sresume) Resume a node-list.

* [sreboot](sreboot) Reboot and resume a node-list.

* [reserve_on_idle](reserve_on_idle) Reserve nodes when they become idle.

* [spowerup](spowerup) and [spowerdown](spowerdown) Power up/down a node-list.

* [showevents](showevents) Show node events in the Slurm database.

* [showpower](showpower) Show node power values.

* [showpower_nvidia](showpower_nvidia) Show Nvidia GPU power values.

* [alive](alive) Check dead nodes with a ping (may be run from crontab every 10 minutes).

* [alive_bmc](alive_bmc) Check node BMCs with a ping (may be run from crontab regularly).

* [psnode](psnode) Do a ```ps``` (process status) on a node-list, but exclude system processes.
  **[Documentation](psnode.md)** with GPU monitoring.

* [sversion](sversion) Print Slurm version on a node-list.

* [checktopology](checktopology) Check consistency of ```/etc/slurm/topology.conf``` with node-list in ```/etc/slurm/slurm.conf```.

* [update_down_node.sh](update_down_node.sh) Compute node OS and firmware updates.
  **[Documentation](node-updates.md)**

The scripts contain documentation of their usage. 

Usage
-----

Copy these scripts to ```/usr/local/bin/```.
If necessary configure any recommended variables in the script.

See [psnode](psnode.md) for an example of its output, and [Compute node OS and firmware updates](node-updates.md)
for rolling updates of the compute nodes.
