# Certificados públicos

Este módulo registra no grafo do Terraform o ciclo de limpeza dos certificados
públicos emitidos pelo Let's Encrypt e armazenados no OCI Certificates.

## Responsabilidades

O Terraform não cria nem renova os certificados, porque a importação exigiria
enviar o certificado, a cadeia e a chave privada ao provider e armazenaria
material criptográfico sensível no state. A Function `fn-certificate-renewer`
será responsável por criar certificados do tipo `IMPORTED` e publicar novas
versões por meio do SDK oficial da OCI.

O módulo mantém somente os nomes determinísticos dos certificados e recursos
`terraform_data` que executam a limpeza durante o `terraform destroy`:

- `ocipizza-public-tls-production-gru`;
- `ocipizza-public-tls-staging-gru`;
- `ocipizza-public-tls-production-vcp`;
- `ocipizza-public-tls-staging-vcp`.

## Exclusão

O script `scripts/certificate-lifecycle.sh` procura o certificado pelo nome na
região correspondente. Se o certificado não existir ou já estiver pendente de
exclusão, a operação termina com sucesso. Se houver associações, o script
interrompe o destroy para impedir a remoção de um certificado ainda utilizado.

Quando o certificado estiver livre, o script agenda sua exclusão no OCI
Certificates. Sem uma data explícita, o serviço aplica o período padrão de
retenção de 30 dias, permitindo cancelar a exclusão durante esse intervalo.

Nenhum PEM, chave privada ou conteúdo do certificado é recebido pelo módulo,
registrado em output ou armazenado no state do Terraform.
