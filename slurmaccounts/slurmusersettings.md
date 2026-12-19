# slurmusersettings

The [slurmusersettings](slurmusersettings) tool manages the Slurm *user* fairshare, QOS and limits
from the configuration file ``/etc/slurm/user_settings.conf``,
which may be created initially with the [slurmusersettings2conf](slurmusersettings2conf) tool.

Back to the [Slurm account and user updating tools](README.md).

## slurmusersettings tool

Manage Slurm *user* fairshare, QOS and limits:

* Create, update or delete Slurm users as defined in the system passwd database.
* Update users' fairshare, QOS and limits configurations.

Usage:

```
slurmusersettings [-u username]
```

The output consists of command lines which could be executed directly by:

```
slurmusersettings | bash
```
It is however recommended to review and edit the commands before actually executing them.

You may configure this value in the script in order to skip system accounts:

```
# Skip users with UID < MINUID
export MINUID=1002
```

Users are considered having NEWUSER status for the first $newuserperiod after the Slurm account was created.
Lower limits may be implemented for NEWUSERs so they do not consume excessive resources.
After $newuserperiod the usual DEFAULT limits will be applied.
You may configure this value in the script:

```
export newuserperiod="30 days"
```

## User configuration file user_settings.conf

The file ```/etc/slurm/user_settings.conf``` defines users' Slurm factors including:

```
fairshare GrpTRES GrpTRESMins MaxTRES MaxTRESPerNode MaxTRESMins GrpTRESRunMins QOS DefaultQOS GrpJobsAccrue MaxJobsAccrue
```

The syntax of this file is 3, 4 or 5 items separated by ":"

```
[DEFAULT|NEWUSER|UNIX_group|username]:[Type]:value[:partition[:cluster]]
Type may be: fairshare, GrpTRES, GrpTRESRunMins, etc.
The partition and cluster fields (4,5) are optional, and defaults are chosen if the fields are omitted.
```

Restriction: The ``value`` field **must not** contain a ``:`` character, for example when specifying a Time parameter.

The [example file](user_settings.conf) in this directory should be edited and copied to ```/etc/slurm/user_settings.conf```.

<details>
<summary>Examples of user_settings.conf (click to open)</summary>

```
# The default fairshare, QOS and limits
DEFAULT:fairshare:1
DEFAULT:GrpTRES:cpu=1200,gres/gpu=20
DEFAULT:GrpTRESRunMins:cpu=3000000
DEFAULT:QOS:normal
DEFAULT:MaxJobs:500
DEFAULT:MaxSubmitJobs:5000
DEFAULT:MaxJobsAccrue:50

# The NEWUSER fairshare, QOS and limits
NEWUSER:fairshare:0
NEWUSER:GrpTRES:cpu=100
NEWUSER:GrpTRESRunMins:cpu=400000
NEWUSER:QOS:normal
NEWUSER:MaxJobs:50
NEWUSER:MaxSubmitJobs:50
NEWUSER:MaxJobsAccrue:10
# Configure "username" so that NEWUSER settings will be ignored
# NEWUSER:username:ignore
# Configure NEWUSER "username" so we do not create this Slurm user
# NEWUSER:username:dontcreate

# UNIX group defaults
camdfac:fairshare:5
camdvip:fairshare:3
camdstud:fairshare:2

# User values that differ from the defaults
user01:fairshare:10
user02:fairshare:1
user03:QOS:normal,high
```

</details>

## slurmusersettings2conf tool

This tool reads your current Slurm database accounts and prints out the slurm user setting file.

Usage:

```
slurmusersettings2conf
```

The output should be copied to the file ```/etc/slurm/user_settings.conf```.
