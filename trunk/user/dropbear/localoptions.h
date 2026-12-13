#ifndef DROPBEAR_LOCALOPTIONS_H_
#define DROPBEAR_LOCALOPTIONS_H_

/* Padavan hostkey paths in /etc/storage/dropbear */
#define RSA_PRIV_FILENAME "/etc/storage/dropbear/rsa_host_key"
#define ECDSA_PRIV_FILENAME "/etc/storage/dropbear/ecdsa_host_key"
#define ED25519_PRIV_FILENAME "/etc/storage/dropbear/ed25519_host_key"

#define NON_INETD_MODE 1
#define INETD_MODE 0
#define DEBUG_TRACE 0
#define DO_MOTD 0
#define DO_HOST_LOOKUP 0

#define DROPBEAR_X11FWD 1
#define DROPBEAR_CLI_NETCAT 0

#define DROPBEAR_DELAY_HOSTKEY 0

#define MAX_UNAUTH_PER_IP 3
#define MAX_UNAUTH_CLIENTS 10
#define MAX_AUTH_TRIES 4

#define XAUTH_COMMAND "/opt/bin/xauth -q"
#define DROPBEAR_SFTPSERVER 1
#define DROPBEAR_PATH_SSH_PROGRAM "/usr/bin/ssh"

#endif /* DROPBEAR_LOCALOPTIONS_H_ */
