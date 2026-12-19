"""Credenciais usadas pelos clientes do SDK da OCI."""

import oci


def get_oci_credentials() -> tuple[dict[str, str], object]:
    """Obtém credenciais da identidade da OCI Function.

    A Function deve autenticar chamadas ao SDK usando Resource Principal. O
    signer é fornecido pelo ambiente OCI Functions e não exige API keys,
    arquivos `~/.oci/config` ou segredos no código.

    Returns:
        Um dicionário de configuração vazio e o Resource Principal signer.

    Raises:
        RuntimeError: Quando o ambiente não fornece um Resource Principal
            válido.
    """

    try:
        signer = oci.auth.signers.get_resource_principals_signer()
    except Exception as error:
        raise RuntimeError(
            'Não foi possível obter o Resource Principal da OCI Function.'
        ) from error

    return {}, signer
