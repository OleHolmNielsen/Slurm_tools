# Testing the power saving scripts

Step 2 of the setup: test that the IPMI tools work before Slurm uses them.

Back to the [Slurm power saving scripts](README.md).
Previous step: [Installation](installation.md). Next step: [Slurm configuration](configuration.md).

## Test the power_statistics tool

The ```power_statistics``` tool uses the ```ipmi-dcmi``` command to gather power usage statistics from the node BMCs.
Example:
```
power_statistics e[001-004]
e001b: Current Power                        : 825 Watts
e002b: Current Power                        : 846 Watts
e003b: Current Power                        : 851 Watts
e004b: Current Power                        : 875 Watts
```

## Test IPMI power scripts

First make sure that the IPMI power scripts are actually working by querying some nodes
as user *slurm* on the *slurmctld* server:
```
[slurm@ctld ~]$ power_ipmi -q d004,d005,c190
c190b: off
d[004-005]b: on
```
Here the nodes' BMC hostnames are being listed.
The BMCs are first tried with the IPMI cipher suite 17, and the BMCs which fail are retried with the fallback cipher suite.
The first attempt always fails for HPE and SuperMicro BMCs, so its failures are only printed with the ``-v`` (verbose) option:
```
[slurm@ctld ~]$ power_ipmi -q -v s001
s001b: privilege level cannot be obtained for this user
Retry with the fallback cipher suite "-I 3" on the BMCs which failed: s001b
s001b: on
```
