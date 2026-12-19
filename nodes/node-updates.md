# Compute node OS and firmware updates

Rolling updates of the OS and firmware of compute nodes with
[update_down_node.sh](update_down_node.sh), [update_software.sh](update_software.sh) and [update_firmware.sh](update_firmware.sh).

Back to the [Slurm node scripts](README.md).

## The design

Keeping your Slurm compute nodes up-to-date with security updates is an important task,
and since updates are now released with a high frequency,
it is desirable to make the updating process as simple and automatic as possible.
The tools documented here offer one possible solution.

Assume that you want to update OS and firmware on a specific set of nodes defined as ```<node-list>```.
It is recommended to update entire partitions (or the entire cluster) at a time
in order to avoid having inconsistent node states in the partitions when new jobs are started.
For an overview of your partitions and their node-lists you may use the command ```sinfo -s```.

The design used in the present approach is:

1. Configure all compute nodes to execute a crontab job script at *every* reboot.
   This script will usually do nothing, except in case the node has a Slurm ```State=down```
   where it will perform the configured updates.

2. Making updates simply consists of rebooting compute node lists with the command ```scontrol reboot asap nextstate=down <node-list>```.
   Here we have employed the Slurm ```State=down``` as a **trigger** telling the update script to perform some actions.

## Configuration

The procedure consists of 3 scripts [update_down_node.sh](update_down_node.sh), [update_software.sh](update_software.sh)
and [update_firmware.sh](update_firmware.sh).

First make some configurations specifically for your environment:

1. Configure variables in the ``CONFIGURE`` section of the [update_down_node.sh](update_down_node.sh) script.

2. Review the [update_software.sh](update_software.sh) script and configure it
   regarding what OS packages to update.

   Optional:
   The firmware update script [update_firmware.sh](update_firmware.sh)
   contains specific functions for updating Dell and Lenovo servers using vendor tools.
   To disable it just comment out this line in the script: ```source /root/$update_firmware```.
   You may need to configure this script where additional functions could be added for your products.

3. Copy the files [update_software.sh](update_software.sh) and [update_firmware.sh](update_firmware.sh)
   to the shared network location ```$SCRIPTDIR```specified in [update_down_node.sh](update_down_node.sh).
   The files will be copied to each compute node and sourced by the [update_down_node.sh](update_down_node.sh) script,
   ensuring the use of only up-to-date scripts distributed from the central server. 

Then add two configurations to all compute nodes:

4. Copy the [update_down_node.sh](update_down_node.sh) file (only) to some or all of the compute nodes
using [ClusterShell](https://wiki.fysik.dtu.dk/niflheim/SLURM#clustershell) (or any other method):
```
clush -bw <node-list> --copy update_down_node.sh --dest /root/
```
5. On the compute nodes append a new entry to root's crontab file ``/var/spool/cron/root``.
```
@reboot cat /root/update_down_node.sh | bash
```
Notes:
* The use of ```cat``` protects against a possible overwrite of the script (up to 128 kB) while executing.
* How you update the crontab file depends on your local management procedures),
  but one way is to create a file ```crontab_root``` and distribute it with:
```
clush -bw <node-list> --copy crontab_root --dest /var/spool/cron/root
```

## Making semi-automatic updates

It is now very easy and simple to **reboot and update** a node-list with this command:
```
scontrol reboot asap nextstate=down <node-list>
```
The nodes will be rebooted as soon as they become idle,
and will be resumed in Slurm following the updates, requiring no further user actions.

Log files of the updates are kept in each node's ```/root``` folder,
namely ```update_down_node.log``` from the crontab job,
and ```update.log``` from the software and firmware updates.

Note: Nodes that have ```State=down``` with a ```Reason=Node unexpectedly rebooted``` are assumed 
to be unrelated to the present update system and will therefore be skipped.

## Power saving: Updating nodes in powered_down state

If you have configured [Slurm power saving](https://slurm.schedmd.com/power_save.html)
there may be powered-off nodes with ```State=powered_down``` which need to be updated,
identify such nodes with ```sinfo -t powered_down```.
However, the ```scontrol reboot``` command will skip such nodes.
The solution is to request Slurm to power up the nodes followed immediately by a reboot:
```
scontrol power up <node-list>
scontrol reboot asap nextstate=down <node-list>
```

## Optional for mixed state nodes

If nodes in the node-list are in non-exclusive (*mixed* state) partitions,
run [reserve_on_idle](reserve_on_idle) to create a reservation for each node
with a *StartTime* when its last currently running job is expected to finish.
This allows Slurm backfill to schedule new jobs only if they can finish before the reservation begins:
```
reserve_on_idle <node-list>
```

NOTE:
The [reserve_on_idle](reserve_on_idle) script creates a
"magic" Slurm ```ReservationName=update-<nodename>``` for the nodes,
but these will be deleted at the end of the [update_down_node.sh](update_down_node.sh) script.

Use ```-s``` or ```--single-reservation``` to create one reservation for the full node-list instead.
The single reservation starts when the last job across all requested nodes is expected to finish,
and implies ```--keep-reservation```.

Then schedule the nodes for reboot through Slurm as soon as they become idle, and set their next state to DOWN
using the ```-d``` option:
```
sreboot -d -r UPDATE <node-list>
```
You can now check nodes regularly (a few times per day) as the rolling updates proceed.

NOTE: The previously published script [update.sh](update.sh) has been superceded by the current method for updating.
