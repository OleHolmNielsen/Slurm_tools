# Installation and configuration of pestat

Back to [pestat](README.md).

## Installation

Copy pestat to a directory in the PATH:

```
wget https://raw.githubusercontent.com/OleHolmNielsen/Slurm_tools/master/pestat/pestat
chmod 755 pestat
cp pestat /usr/local/bin
```

If installing as a normal user, copy to the ~/bin for example:

```
cp pestat ~/bin
```

If desired copy pestat.conf:

```
wget https://raw.githubusercontent.com/OleHolmNielsen/Slurm_tools/master/pestat/pestat.conf
cp pestat.conf /etc/
```

Edit pestat.conf according to your needs.
Users may copy and edit this file as ```$HOME/.pestat.conf```.

## Configuration

pestat finds the Slurm commands (sinfo, squeue, scontrol, sacctmgr) in the PATH.
If they are installed in a directory which is not in the PATH,
set this directory in the pestat configuration file, for example:

```
prefix=/opt/slurm/bin
```

The global configuration file for pestat: ```/etc/pestat.conf```

Per-user configuration file for pestat: ```$HOME/.pestat.conf```

It is strongly recommended that you do not change the pestat script itself,
but make changes only in the above mentioned configuration files for pestat
to suit your needs.

Please write to the author if additional configurations should be made possible.
