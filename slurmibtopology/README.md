Infiniband topology tool slurmibtopology.sh for Slurm
-----------------------------------------------------

The [slurmibtopology.sh](slurmibtopology.sh) script creates a Slurm ```topology.conf``` file to get the correct node and switch Infiniband connectivity.

Prerequisites
-------------

The OFED command ```ibnetdiscover```.
On EL8/9 Linux install this package:

```
  dnf install infiniband-diags
```

Usage
-----

```
Usage: slurmibtopology.sh [-c] [-V] [-h]
where:
        -c: comments in the output will be filtered
        -V: Version information
        -h: Print this help information
```

The comments are useful to understand the output of ```ibnetdiscover```,
but you may want to filter them using -c.

Generating topology.conf
------------------------

The ``topology.conf`` lines are printed on stdout, and the check of the Infiniband interface
and other messages are printed on stderr, so the output can be saved directly to a file:

```
slurmibtopology.sh > topology.conf.new
```

Then:

1. Review the ``Switches=`` lines, which need to be checked and edited for correctness,
   see https://slurm.schedmd.com/topology.html.
2. Copy the file to ``/etc/slurm/topology.conf`` (keep a copy of the previous file).
3. Check that the nodes in ``/etc/slurm/topology.conf`` agree with the Slurm node list
   using [checktopology](../nodes/checktopology), which always reads ``/etc/slurm/topology.conf``.

Example output on a cluster with a single switch:

```
#
# IB switch no. 1: ibsw1 GUID: 0xfc6a1c0300d5ad80 Description: MF0;mell02:MQM9700/U1
#
# Switch neighbor  CA  with 26 links
# Total number of links in this switch =  26
SwitchName=ibsw1 Nodes=b[021-024],e[074,076,078,080,082,084],sd[651-657]
```
