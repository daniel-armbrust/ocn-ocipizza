# Como criar um par de chaves SSH

Entre no diretório usado pelo Terraform:

~~~bash
cd $HOME/ocn-ocipizza/terraform/keys
~~~

Crie um par para o bastion, um par para os Compute Firewalls e outro para os
worker nodes do OKE:

~~~bash
ssh-keygen -t ed25519 -a 100 -f bastion -C "ocipizza-bastion"
ssh-keygen -t ed25519 -a 100 -f firewall -C "ocipizza-firewall"
ssh-keygen -t ed25519 -a 100 -f worker-nodes -C "ocipizza-worker-nodes"
~~~

Cada comando solicitará:

1. Uma senha opcional para proteger a chave privada.
2. A confirmação da senha, quando informada.

Ao final, serão criados dois arquivos:

- a chave privada, que deve permanecer protegida e nunca deve ser compartilhada;
- a chave pública, identificada pela extensão `.pub`, que pode ser instalada nos recursos que aceitarão conexões SSH.

Restrinja as permissões da chave privada:

~~~bash
chmod 0400 bastion firewall worker-nodes
~~~

Para conferir a chave pública:

~~~bash
ssh-keygen -y -f firewall
ssh-keygen -y -f worker-nodes
~~~

O conteúdo exibido deve corresponder ao conteúdo do arquivo público gerado.

Por padrão, o Terraform lê automaticamente as chaves públicas destes arquivos:

- `terraform/keys/firewall.pub` para `TF_VAR_firewall_ssh_public_key`;
- `terraform/keys/worker-nodes.pub` para `TF_VAR_oke_worker_ssh_public_key`;
- `terraform/keys/bastion.pub` para `TF_VAR_bastion_ssh_public_key`.

Não é necessário exportar essas variáveis. Caso queira usar outros arquivos ou
conteúdos, elas podem ser sobrescritas antes do `terraform plan` ou
`terraform apply`:

~~~bash
export TF_VAR_firewall_ssh_public_key="$(cat $HOME/ocn-ocipizza/terraform/keys/firewall.pub)"
export TF_VAR_oke_worker_ssh_public_key="$(cat $HOME/ocn-ocipizza/terraform/keys/worker-nodes.pub)"
export TF_VAR_bastion_ssh_public_key="$(cat $HOME/ocn-ocipizza/terraform/keys/bastion.pub)"
~~~

A chave `bastion` é referenciada automaticamente por `terraform/gru.tf` em
`terraform/keys/bastion.pub`. A chave privada `terraform/keys/bastion` é usada
somente pelo script local de conexão e nunca é enviada ao Terraform ou
versionada.
