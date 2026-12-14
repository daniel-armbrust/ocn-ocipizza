#
# bastion/datasource.tf
#

# Consulta o IP público do operador para restringir a allowlist do Bastion.
data "external" "my_public_ip" {
  program = [
    "bash",
    "${path.module}/../../scripts/my-public-ip.sh",
    "--terraform",
  ]
}
