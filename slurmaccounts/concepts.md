# Basic concepts

The concepts of the Slurm account and user updating tools.

Back to the [Slurm account and user updating tools](README.md).

## UNIX groups and Slurm accounts

The mapping of UNIX groups onto Slurm accounts is the fundamental concept of this project!
UNIX group names (the UNIX ```group``` file) are used to define the corresponding Slurm account names.
In the present project we have chosen the users' UNIX groups as the bottom level (leaf nodes) of the Slurm account tree.

In this setup, the user's primary UNIX group becomes the user's Slurm *Default account*.
If the user has any secondary UNIX group memberships, the user is also added to the corresponding Slurm accounts (if they exist).
To print all groups to which a username belongs:
```
id --name --groups <username>
```

## Restrictions

There are restrictions in these tools:

* One or more UNIX groups may map uniquely onto a Slurm account.
However, we do not support Slurm setups where one UNIX group has been mapped onto multiple, distinct Slurm accounts.

* We do not support per-user UNIX groups where each username's primary UNIX group is the same as the username (groupname=username).

## The user database

The tools read the UNIX user database using the commands ```getent passwd``` and ```getent group```.
If these commands list the complete user database relevant for Slurm, you should be ready to start.
Furthermore, the Slurm command ```sacctmgr``` is used to read the list of Slurm accounts.

These tools may be run by any non-administrator account initially while you test whether they work as expected in your environment.
The configuration files ```accounts.conf``` and ```user_settings.conf``` files would have to be placed in a temporary location while testing.

## The account tree and the users

* Firstly, you can define a hierarchical tree of Slurm accounts from the top-level root and down through the organization.
Use the UNIX group names to define the bottom level of the account tree.
Creation of this tree is the purpose of the [slurmaccounts](slurmaccounts.md) tool.
You may use the [slurmaccounts2conf](slurmaccounts.md#slurmaccounts2conf-tool) tool to create a configuration file using the contents of your current Slurm database.

* Secondly, when the account tree has been defined, users can be defined in the Slurm database.
This is the purpose of the [slurmusersettings](slurmusersettings.md) tool.
The user's Slurm ```default account``` is selected to be the primary UNIX group name at the bottom of the account tree.
Furthermore, a number of user settings can be defined in the configuration file:
```fairshare GrpTRES GrpTRESMins MaxTRES MaxTRESPerNode MaxTRESMins GrpTRESRunMins QOS DefaultQOS MaxJobsAccrue GrpJobsAccrue```.

When Slurm accounts are added, removed or modified in the configuration files, or UNIX users are changed in the system passwd/group files,
rerun the tools to pick up the changes to the Slurm database.
