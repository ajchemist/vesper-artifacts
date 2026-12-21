#!/bin/bash
# Builds OpenSSH inside an Amazon Linux 2023 container and writes a tarball to /out.
# Inputs are pinned in build/openssh.env: source sha256 + release key signature, base image digest, dnf release.
set -euo pipefail
. /w/build/openssh.env
arch="$(uname -m)"
dnf -y -q --releasever="$AL2023_RELEASEVER" install gcc make openssl-devel zlib-devel pam-devel tar gzip >/dev/null
cd /tmp
curl -fsSL --proto '=https' --tlsv1.2 -o src.tar.gz "$OPENSSH_URL"
curl -fsSL --proto '=https' --tlsv1.2 -o src.tar.gz.asc "$OPENSSH_URL.asc"
echo "$OPENSSH_SHA256  src.tar.gz" | sha256sum -c -
export GNUPGHOME=/tmp/gnupg; mkdir -m 700 "$GNUPGHOME"   # signature check only: no gpg-agent
gpg --batch --no-autostart --dearmor < /w/keys/openssh-release.asc > /tmp/openssh-release.gpg
gpg --batch --no-autostart --no-default-keyring --keyring /tmp/openssh-release.gpg --status-fd 1 \
    --verify src.tar.gz.asc src.tar.gz 2>/dev/null | grep -q "^\[GNUPG:\] VALIDSIG $OPENSSH_SIGNING_FPR " \
  || { echo "release key signature does not verify" >&2; exit 1; }
mkdir src && tar -xzf src.tar.gz -C src --strip-components=1 && cd src
./configure --prefix=/opt/openssh --sysconfdir=/etc/ssh --with-pam --with-privsep-path=/usr/share/empty.sshd \
  --with-privsep-user=sshd --with-pid-dir=/run >/dev/null
make -j"$(nproc)" >/dev/null
make install-nokeys DESTDIR=/tmp/stage >/dev/null
/tmp/stage/opt/openssh/bin/ssh -V 2>&1 | grep -q "OpenSSH_$OPENSSH_VERSION"
/tmp/stage/opt/openssh/bin/ssh -Q key | grep -qx ssh-mldsa44-ed25519
/tmp/stage/opt/openssh/bin/ssh -Q kex | grep -qx mlkem768x25519-sha256
# ship only /opt/openssh (the node writes its own /etc/ssh)
rm -rf /tmp/stage/etc
name="openssh-$OPENSSH_VERSION-al2023-$arch.tar.gz"
tar --sort=name --mtime='2000-01-01 00:00Z' --owner=0 --group=0 --numeric-owner -C /tmp/stage -cf - opt | gzip -n -9 > "/out/$name"
( cd /out && sha256sum "$name" > "$name.sha256" )
cat "/out/$name.sha256"
