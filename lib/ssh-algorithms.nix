# SSH algorithm allowlists shared by sshd, the system-wide and the user SSH client.
# NIST curves (ECDSA/ECDH, incl. sk-ecdsa) are excluded on purpose: prefer hybrid PQC key exchange,
# Curve25519 and fixed 4096-bit DH / RSA-SHA2-512 as non-ECC fallbacks.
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
  ];
}
