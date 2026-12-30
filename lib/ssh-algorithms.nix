# SSH algorithm allowlists shared by sshd, the system-wide and the user SSH client.
# NIST P-256 (incl. sk-ecdsa, which only exists for P-256) is excluded on purpose, ECDSA keys on
# P-384 and P-521 are allowed. Key exchange uses no NIST curves: prefer hybrid PQC, Curve25519 and
# fixed 4096-bit DH as non-ECC fallback.
{
  kexAlgorithms = [
    "mlkem768x25519-sha256"
    "sntrup761x25519-sha512"
    "sntrup761x25519-sha512@openssh.com"
    "curve25519-sha256"
    "curve25519-sha256@libssh.org"
    "diffie-hellman-group16-sha512"
  ];

  keyAlgorithms = [
    "ssh-ed25519-cert-v01@openssh.com"
    "sk-ssh-ed25519-cert-v01@openssh.com"
    "rsa-sha2-512-cert-v01@openssh.com"
    "rsa-sha2-256-cert-v01@openssh.com"
    "ssh-ed25519"
    "sk-ssh-ed25519@openssh.com"
    "rsa-sha2-512"
    "rsa-sha2-256"
    # last, so that hosts already known by their RSA key don't switch to an unknown ECDSA key
    "ecdsa-sha2-nistp384-cert-v01@openssh.com"
    "ecdsa-sha2-nistp521-cert-v01@openssh.com"
    "ecdsa-sha2-nistp384"
    "ecdsa-sha2-nistp521"
  ];
}
