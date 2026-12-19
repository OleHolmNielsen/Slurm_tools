Slurm database dump backup scripts
----------------------------------

Some convenient scripts for managing Slurm database dump backups:

* [slurm_acct_db_backup](slurm_acct_db_backup): ```logrotate``` script for daily database dumps in ```/var/log/mariadb/```.

  Please note that SELinux restricts ```logrotate``` to create files only under ```/var/log/```.

  You have to create an empty backup file initially: ```touch /var/log/mariadb/slurm_acct_db_backup.bz2```

  Set the database password in the ``mysqldump`` command (see the security recommendation below),
  and copy the file to ``/etc/logrotate.d/``.
  Test it with ``logrotate -dv /etc/logrotate.d/slurm_acct_db_backup``.

* [mysqlbackup](mysqlbackup): Script for making a database dump (with backup) from crontab.
  ```
  mysqlbackup [-v]
  ```
  Set the variables ``HOST``, ``USER`` and ``PWD`` (the database password) in the script.
  The dump is written to ``/var/log/mariadb/mysqldump_slurm_acct_db.bz2`` (compressed with ``lbzip2``, or ``.gz`` with ``gzip``),
  and the previous dump is kept as a ``.BAK`` file.
  The option ``-v`` prints the compression command and the dump files.
  Copy the script to ``/usr/local/bin/`` and run it daily from root's crontab, for example:
  ```
  30 3 * * * /usr/local/bin/mysqlbackup
  ```

Security recommendation
-----------------------

Both scripts give the database password on the ``mysqldump`` command line (``--password=...``),
where any user on the database server can see it with ``ps`` while the dump is running.
It is more secure to keep the password in an option file which only root can read,
for example ``/root/.my.cnf``:
```
[mysqldump]
user=root
password=<DATABASE-PASSWORD>
```
and protect it with:
```
chmod 600 /root/.my.cnf
```
Then remove the ``--password=...`` option from the ``mysqldump`` commands in the scripts.
``mysqldump`` reads ``/root/.my.cnf`` when it runs as root, as it does from root's crontab.
With SELinux, ``logrotate`` may not be allowed to read files in ``/root``:
test the ``slurm_acct_db_backup`` dump after the change, and see ``/var/log/audit/audit.log`` in case of SELinux errors.
