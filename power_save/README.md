Slurm power saving scripts
==========================

The present Slurm power saving scripts have been designed to be called from the Slurm controller ```slurmctld```
using the ```slurm.conf``` resume and suspend programs discussed below.
The programs can also be called directly from the command line.
They will call different helper scripts according to the type of power management relevant for different types of nodes.

The power management type for each node set is configured as *node features* in ```slurm.conf```,
see [Power management types](#power-management-types-node-features) below.

In case you want to use the IPMI based tool ```power_ipmi```, please configure all the
[IPMI](https://en.wikipedia.org/wiki/Intelligent_Platform_Management_Interface) tools discussed below.

General Slurm configurations related to power saving are described in the page https://slurm.schedmd.com/power_save.html.

Power management types (node features)
--------------------------------------

Each node gets exactly one *node feature* in ``slurm.conf`` that names its power management type ``power_<type>``,
for example ``Feature=...,power_ipmi``.
When Slurm calls ``noderesume`` or ``nodesuspend``, these scripts look up the features of the nodes
and call the helper script with the same name as the feature:

| Node feature | Helper script | Used for |
|---|---|---|
| ``power_ipmi`` | [power_ipmi](power_ipmi) | On-premises nodes, powered on/off through their BMC with IPMI |
| ``power_azure`` | [power_azure](power_azure) | Azure cloud nodes, started or deallocated |
| ``power_noaction`` | [power_noaction](power_noaction) | Testing: a dummy without any power action, and a template for new types |

Nodes without any of these features are ignored by the scripts.
To add a new type, such as ``power_redfish``, write a helper script ``power_redfish`` (using ``power_noaction`` as a template),
and add a matching block to ``noderesume`` and ``nodesuspend``, where each type is handled by its own few lines.

Setting up power saving
-----------------------

Follow these steps in order:

1. **[Installation](installation.md)**: prerequisites (FreeIPMI, ClusterShell), copying the scripts,
   and configuring the IPMI login and the sysadmin E-mail address.

2. **[Testing the scripts](testing.md)**: check that ``power_statistics`` and ``power_ipmi`` can reach the node BMCs.

3. **[Slurm configuration](configuration.md)**: the [power_&lt;type&gt;](#power-management-types-node-features) node features, the log files,
   and the ``slurm.conf`` parameters, with some important points about [SuspendTime](https://slurm.schedmd.com/slurm.conf.html#OPT_SuspendTime) and [SuspendExcStates](https://slurm.schedmd.com/slurm.conf.html#OPT_SuspendExcStates).

Important notes
---------------

1. Manual power up/down of nodes can be performed by the
[scontrol power](https://slurm.schedmd.com/scontrol.html#OPT_power) command:
   ```
   scontrol power down [asap|force] <NodeList>
   scontrol power up <NodeList>
   ```
2. **Important:** The Slurm power down/up functions ONLY apply to *idle* nodes which 
   are controlled by the Slurm power saving logic.
   Nodes in ```down, drain``` or other states are IGNORED,
   and such nodes may in stead be handled by manual execution of the [ResumeProgram](https://slurm.schedmd.com/slurm.conf.html#OPT_ResumeProgram) script 
as configured in ```slurm.conf```:
   ```
   ResumeProgram=/usr/local/bin/noderesume
   ```
   for example by:
   ```
   /usr/local/bin/noderesume <NodeList>
   ```

The scripts
-----------

### Called by slurmctld

* [noderesume](noderesume) The [ResumeProgram](https://slurm.schedmd.com/slurm.conf.html#OPT_ResumeProgram): resume (power up) the nodes, using the helper script of each node's [power_&lt;type&gt;](#power-management-types-node-features) feature.
  ```
  noderesume <NodeList>
  ```

* [nodesuspend](nodesuspend) The [SuspendProgram](https://slurm.schedmd.com/slurm.conf.html#OPT_SuspendProgram): suspend (power down) the nodes, using the helper script of each node's [power_&lt;type&gt;](#power-management-types-node-features) feature.
  ```
  nodesuspend <NodeList>
  ```

* [nodefailresume](nodefailresume) The [ResumeFailProgram](https://slurm.schedmd.com/slurm.conf.html#OPT_ResumeFailProgram): log the nodes which failed to resume and notify the sysadmin by E-mail.

### Helper scripts for each power management type

* [power_ipmi](power_ipmi) Resume, suspend, power off, power cycle, reset or query nodes with IPMI (FreeIPMI tools).
  ```
  power_ipmi [-r|-s|-f|-c|-R|-q|-h] [-v] [-b suffix] nodelist
  ```

* [power_azure](power_azure) Resume or suspend (deallocate) Azure cloud nodes.
  ```
  power_azure [-r|-s|-h]
  ```

* [power_noaction](power_noaction) A dummy power saving script without any power action, which may serve as a template for your own power_save module.
  ```
  power_noaction [-r|-s|-h] nodelist
  ```

### Other tools

* [power_statistics](power_statistics) Get power usage statistics from the node BMCs with IPMI.
  ```
  power_statistics nodelist
  ```

* [ipmi_setup](ipmi_setup) Helper script for the initial setup of the IPMI login, to be run once on every compute node.
