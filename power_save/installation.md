# Installation of the power saving scripts

Step 1 of the setup: prerequisites, installation and configuration of the scripts.

Back to the [Slurm power saving scripts](README.md). Next step: [Testing the scripts](testing.md).

## Prerequisites

1. Slurm's power saving (prior to version 22.05.6) requires Slurm to be built with JSON support as described in the Wiki page
   [Slurm configuration for cloud nodes](https://wiki.fysik.dtu.dk/Niflheim_system/Slurm_cloud_bursting/#slurm-configuration-for-cloud-nodes).
   This is described in [ticket 14925](https://support.schedmd.com/show_bug.cgi?id=14925).

2. In case you want to use the IPMI based tool ```power_ipmi```, 
   you must install the GNU [FreeIPMI](https://www.gnu.org/software/freeipmi/) packages:
   ```
   dnf install freeipmi freeipmi-devel
   ```

3. The scripts in the present project require the [nodeset](https://clustershell.readthedocs.io/en/latest/tools/nodeset.html) command from the
   [ClusterShell](https://wiki.fysik.dtu.dk/Niflheim_system/Slurm_operations/#clustershell) package,
   install it as RPM packages by:
   ```
   dnf install epel-release
   dnf install clustershell
   ```

## Copy the scripts

Copy these scripts to ```/usr/local/bin/```:
```
cp noderesume nodefailresume nodesuspend power_ipmi power_azure power_statistics /usr/local/bin/
```

## Configure script variables

We need to configure the BMC's DNS hostname as well as the IPMI administrator username and password for the ```ipmipower``` command.
For security reasons the username/password should be kept in a separate file which cannot be read by normal users.
The helper script ```ipmi_setup``` may be useful for setting up IPMI on every compute node.

Add these lines to the slurm user's ```.bashrc``` file (and for other users who need to execute the script)
which should export variables for ```power_ipmi```, for example:
```
export IPMI_USER=root
export IPMI_PASSWORD=<verysecretpassword>
# Define the node BMC DNS name: BMC DNS-name is the node name plus this suffix:
export BMC_SUFFIX="b"
```
This file will be sourced by the scripts.

In the ```nodefailresume``` script configure the sysadmin E-mail address in this line (the default is ``root``):
```
slurm_notify="root"
```
