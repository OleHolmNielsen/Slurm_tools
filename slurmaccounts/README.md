Slurm account and user updating tools
=====================================

Maintenance of Slurm accounts and user settings is a tedious and error-prone task if done manually.
The tools in this project offer a way of defining and configuring Slurm accounts and user settings by means of 
some tools with corresponding configuration files, which you use to define your site's preferences.

The mapping of UNIX groups onto Slurm accounts is the fundamental concept of this project,
see the **[Basic concepts](concepts.md)** before you start.

Presentations
-------------

The work in this project was presented at the *Slurm User Group* (SLUG) meeting in Salt Lake City on September 18, 2019 
and the slides are in [this PDF file](Slurm_account_synchronization.pdf).

Getting started
---------------

Configuration files: Steps 1 and 2 are used only during the initial setup:

1. Create the ```/etc/slurm/accounts.conf``` file by running the [slurmaccounts2conf](slurmaccounts.md#slurmaccounts2conf-tool) tool.

2. Create the ```/etc/slurm/user_settings.conf``` file by running the [slurmusersettings2conf](slurmusersettings.md#slurmusersettings2conf-tool) tool.

Review the new files in ```/etc/slurm/``` to make sure they correctly reflect your account hierarchy and user settings.

From now on you may update these configuration files and subsequently use the following tools to print commands for updating the Slurm database:

3. Run ```slurmaccounts``` to update your account hierarchy when new (group) accounts are added or accounts deleted.

4. Run ```slurmusersettings``` to update your Slurm user settings.

5. Run [showuserlimits](../showuserlimits/) to display a Slurm user's limits, or the limits of all users.

These commands don't modify the Slurm database, they only print commands which you should review before actually executing them.

The tools
---------

### Accounts and user settings

* [slurmaccounts](slurmaccounts) Set up (or reconfigure) the hierarchical tree of Slurm accounts from ``/etc/slurm/accounts.conf``.
  **[Documentation](slurmaccounts.md)**
  ```
  slurmaccounts
  ```

* [slurmaccounts2conf](slurmaccounts2conf) Print the ``accounts.conf`` file from the accounts in the Slurm database.
  **[Documentation](slurmaccounts.md#slurmaccounts2conf-tool)**
  ```
  slurmaccounts2conf
  ```

* [slurmusersettings](slurmusersettings) Create, update or delete Slurm users, and update their fairshare, QOS and limits,
  from ``/etc/slurm/user_settings.conf``.
  **[Documentation](slurmusersettings.md)**
  ```
  slurmusersettings [-u username]
  ```

* [slurmusersettings2conf](slurmusersettings2conf) Print the ``user_settings.conf`` file from the user settings in the Slurm database.
  **[Documentation](slurmusersettings.md#slurmusersettings2conf-tool)**
  ```
  slurmusersettings2conf
  ```

### User reports and maintenance

* [slurmusertable](slurmusertable) List the usernames with their creation and modification times from the Slurm database ``user_table``.
  **[Documentation](usertools.md#slurmusertable-tool)**
  ```
  slurmusertable [username(s)]
  ```

* [showrecentusers](showrecentusers) Print the Slurm user settings of recently added users that may need to be updated.
  **[Documentation](usertools.md#showrecentusers-tool)**

* [showdeletedusers](showdeletedusers) Print the Slurm users which have been deleted from the passwd database or have expired.
  **[Documentation](usertools.md#showdeletedusers-tool)**

* [showusertres](showusertres) Show user GrpTRES values, optionally only if greater than some values.
  **[Documentation](usertools.md#showusertres-tool)**
  ```
  showusertres [-c num_cpus] [-g num_gpus] [-n num_nodes] | [-u username] | [-h]
  ```

* [updateuserlimits](updateuserlimits) Update user limits temporarily, for example increasing limits during weekends.
  **[Documentation](usertools.md#updateuserlimits-tool)**
  ```
  updateuserlimits [-r | -h] [list of usernames separated by spaces]
  ```
