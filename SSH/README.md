Creating the user SSH v2 AUTHORIZEDKEYS file
--------------------------------------------

The [authorized_keys](authorized_keys) tool sets up passwordless SSH logins between the cluster nodes
for the user's own account, where the home directory is shared by the nodes.

The tool will generate SSH public/private keypairs
for the SSH keytypes ``ed25519`` (recommended) and ``rsa`` (for compatibility with old clients)
using the ```ssh-keygen``` tool.
DSA keys are not generated, since they are not accepted by current OpenSSH versions.
Already existing SSH keys will not be modified.

Beware: An empty passphrase is used which means a lower security level
than what may be required by your organization.

The ```authorized_keys``` tool will add any new SSH keys to the $HOME/.ssh/authorized_keys file,
but already existing keys in the file will not be modified.

Run the tool as the user, without any options:
```
authorized_keys
```

Post-quantum security
---------------------

OpenSSH does not offer post-quantum key types for user keys, and ``ed25519`` keys are still recommended.
The quantum threat to SSH is that encrypted sessions recorded today may be decrypted in the future,
and this is prevented by a post-quantum *key exchange*, which is configured on the systems and not by the user keys.
OpenSSH 9.9 and later supports the hybrid post-quantum key exchange ``mlkem768x25519-sha256``
(and ``sntrup761x25519-sha512``), check with ``ssh -Q kex``.

On EL9 systems the ``DEFAULT`` crypto policy does not enable these algorithms.
The ``PQ`` crypto subpolicy enables them (as root):
```
update-crypto-policies --set DEFAULT:PQ
```
This changes the policy for all cryptography on the system (including TLS), so please test it on one node first.
