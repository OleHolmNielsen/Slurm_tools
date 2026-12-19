# Slurm configuration for power saving

Step 3 of the setup: the node features, the log files and the ``slurm.conf`` parameters.

Back to the [Slurm power saving scripts](README.md). Previous step: [Testing the scripts](testing.md).

## Adding node features

The ```nodesuspend``` and ```noderesume``` scripts require the addition of *node features*
in [slurm.conf](https://slurm.schedmd.com/slurm.conf.html#SECTION_NODE-CONFIGURATION).

Each node must have one node feature ``power_<type>`` (see [Power management types](README.md#power-management-types-node-features)), for example:

```
NodeName=node[001-100] Feature=xeon2650v4,opa,xeon24,power_ipmi
NodeName=cloud[001-100] Feature=xeon8272cl,power_azure
```

The features are used by the ```nodesuspend``` and ```noderesume``` scripts
to identify the power management features associated with each node.
The scripts currently handle ``power_ipmi``, ``power_azure``, and ``power_noaction`` features,
but other features may be added.

## Logging of power savings

The power saving script logs actions in files in the Slurm log directory:
```
/var/log/slurm/power_ipmi.log
/var/log/slurm/power_noaction.log
/var/log/slurm/power_azure.log
/var/log/slurm/nodefailresume.log
```
The log files must be writable by the slurm user, verify by:

```
scontrol show config | grep SlurmUser
ls -la /var/log/slurm
```

## slurm.conf configuration

Configure ```slurm.conf``` with appropriate resume and suspend parameters ([ResumeProgram](https://slurm.schedmd.com/slurm.conf.html#OPT_ResumeProgram), [ResumeRate](https://slurm.schedmd.com/slurm.conf.html#OPT_ResumeRate), [ResumeFailProgram](https://slurm.schedmd.com/slurm.conf.html#OPT_ResumeFailProgram) and [SuspendProgram](https://slurm.schedmd.com/slurm.conf.html#OPT_SuspendProgram)):
```
ResumeProgram=/usr/local/bin/noderesume
ResumeRate=60
ResumeFailProgram=/usr/local/bin/nodefailresume
SuspendProgram=/usr/local/bin/nodesuspend
```

There are some additional configurations which are used when the cluster contains nodes using power saving (including cloud nodes):

```
# Exceptions to the node suspend/resume logic (partitions):
SuspendExcParts=xeon8,xeon16,xeon24	# Example
SuspendExcNodes=onprem[001-002]		# Example
SlurmctldParameters=idle_on_node_suspend,cloud_dns
ResumeTimeout=600
SuspendTimeout=120
DebugFlags=Power
TreeWidth=65536		# Configure TreeWidth only when cloud nodes are used
```

In [ticket 14270](https://support.schedmd.com/show_bug.cgi?id=14270) (resolved in 23.02)
there is a workaround for ```slurm.conf``` to make cloud nodes visible to sinfo:
```
PrivateData=cloud
```

## Important points

**Note** some important points:

* If you set [SuspendTime](https://slurm.schedmd.com/slurm.conf.html#OPT_SuspendTime) to anything but INFINITE (or -1), **power saving shutdown of all idle nodes will commence immediately** as soon as you reconfigure Slurm!

* It is recommended to omit the global parameter and leave it with the default value [```SuspendTime=INFINITE```](https://slurm.schedmd.com/slurm.conf.html#OPT_SuspendTime).   
  In stead define it only on any relevant partitions ([partition SuspendTime](https://slurm.schedmd.com/slurm.conf.html#OPT_SuspendTime_2)), for example:

  ```
  PartitionName=my_partition SuspendTime=3600
  ```

* Nodes that are in multiple partitions which have different [SuspendTime](https://slurm.schedmd.com/slurm.conf.html#OPT_SuspendTime_2) values,
  the power saving may behave unexpectedly.

* The Slurm control daemon must be restarted to initially enable power saving mode:
  ```
  systemctl restart slurmctld
  ```
  When changes are made subsequently, it suffices to reconfigure the Slurm controller:
  ```
  scontrol reconfig
  ```
  Enablement of the *power_save* module will be shown in ```slurmctld.log``` like:
  ```
  <timestamp> power_save module, excluded nodes ...
  ```
* Compute nodes that are drained for maintenance purposes will be suspended and later resumed when needed by jobs.
  This is highly undesirable!   

  This issue has been resolved in Slurm 23.02 by [ticket 15184](https://support.schedmd.com/show_bug.cgi?id=15184) which introduces a new slurm.conf parameter [SuspendExcStates](https://slurm.schedmd.com/slurm.conf.html#OPT_SuspendExcStates).
  This permits to configure node states which you want to be excluded from power saving suspension.
  Valid states for [SuspendExcStates](https://slurm.schedmd.com/slurm.conf.html#OPT_SuspendExcStates) include:

  ```
  CLOUD, DOWN, DRAIN, DYNAMIC_FUTURE, DYNAMIC_NORM, FAIL, INVALID_REG, MAINTENANCE, NOT_RESPONDING, PERFCTRS, PLANNED, RESERVED
  ```
  We recommend to configure [``SuspendExcStates=DOWN,DRAIN,FAIL``](https://slurm.schedmd.com/slurm.conf.html#OPT_SuspendExcStates).
