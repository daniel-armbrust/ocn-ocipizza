"""Serviço para publicar e verificar os desafios DNS-01."""

import logging
import time
from typing import Any

import dns.exception
import dns.resolver
import oci

from app.config.settings import Settings
from app.dependencies.oci_credentials import get_oci_credentials


logger = logging.getLogger(__name__)


class DnsService:
    """Gerencia os registros TXT temporários do desafio DNS-01."""

    def __init__(
            self,
            settings: Settings,
            oci_dns_client: Any,
            resolver: Any | None = None
    ) -> None:
        """
        Inicializa o serviço com clientes externos injetáveis.

        Args:
            settings: Configurações validadas da Function.
            oci_dns_client: Cliente do OCI DNS usado para alterar a zona.
            resolver: Resolvedor DNS opcional usado para verificar a
                propagação pública dos registros.
        """

        self.settings = settings
        self.oci_dns_client = oci_dns_client
        self.resolver = resolver or dns.resolver.Resolver()

    def create_challenge_records(
            self,
            challenges: list[dict[str, Any]]
    ) -> list[dict[str, Any]]:
        """
        Cria na zona DNS pública do OCI os registros TXT necessários para os
        desafios ACME.

        Args:
            challenges: Desafios retornados pelo `AcmeService`, contendo
                `record_name` e `record_value`.

        Returns:
            Registros processados, incluindo o indicador de criação nesta
            execução para permitir uma limpeza segura posteriormente.

        Raises:
            oci.exceptions.ServiceError: Quando o OCI DNS não aceita a
                alteração da zona.
        """

        records = []

        for challenge in challenges:
            record = self._build_record(challenge)
            already_exists = self._record_exists(record)

            if not already_exists:
                self._patch_record('ADD', record)

            records.append({
                'challenge': challenge,
                'record': record,
                'created': not already_exists
            })

        return records

    def wait_for_propagation(
            self,
            records: list[dict[str, Any]]
    ) -> None:
        """
        Aguarda os registros TXT ficarem visíveis no DNS público.

        Args:
            records: Registros retornados por `create_challenge_records`.

        Raises:
            TimeoutError: Quando algum registro não é encontrado dentro do
                tempo configurado.
        """

        logger.info(
            'Aguardando propagação DNS dos desafios usando os resolvers %s.',
            getattr(self.resolver, 'nameservers', 'não informado')
        )

        deadline = time.monotonic() + (
            self.settings.dns_propagation_timeout_seconds
        )

        while time.monotonic() < deadline:
            if all(self._is_propagated(item) for item in records):
                return

            time.sleep(self.settings.dns_propagation_interval_seconds)

        # TODO: Enviar um e-mail de alerta quando a propagação exceder o prazo.
        domains = [item['record'].domain for item in records]
        logger.error(
            'Propagação DNS não confirmada para %s usando os resolvers %s.',
            domains,
            getattr(self.resolver, 'nameservers', 'não informado')
        )
        raise TimeoutError(
            'Os registros TXT do desafio ACME não foram propagados dentro '
            'do tempo configurado.'
        )

    def remove_challenge_records(
            self,
            records: list[dict[str, Any]]
    ) -> None:
        """
        Remove somente os registros TXT criados por esta execução.

        Args:
            records: Registros retornados por `create_challenge_records`.

        Raises:
            oci.exceptions.ServiceError: Quando o OCI DNS não aceita a
                remoção do registro.
        """

        for item in records:
            if item['created']:
                self._patch_record('REMOVE', item['record'])

    def _build_record(self, challenge: dict[str, Any]) -> Any:
        """
        Monta o registro TXT no formato aceito pelo OCI DNS.

        Args:
            challenge: Desafio com nome e valor do registro TXT.

        Returns:
            Registro TXT pronto para uma operação de alteração no OCI DNS.
        """

        return oci.dns.models.Record(
            domain=challenge['record_name'],
            rtype='TXT',
            rdata=f'"{challenge["record_value"]}"',
            ttl=self.settings.dns_ttl_seconds
        )

    def _record_exists(self, record: Any) -> bool:
        """
        Verifica se o mesmo valor TXT já existe na zona DNS.

        Args:
            record: Registro TXT que será procurado na zona configurada.

        Returns:
            `True` quando já existe um registro com o mesmo nome e valor;
            caso contrário, `False`.

        Raises:
            oci.exceptions.ServiceError: Quando o OCI DNS não consegue
                consultar os registros da zona.
        """

        response = self.oci_dns_client.get_zone_records(
            self.settings.oci_dns_zone_id,
            domain=record.domain,
            rtype='TXT'
        )

        return any(
            existing.rdata == record.rdata
            for existing in response.data.items
        )

    def _patch_record(self, operation: str, record: Any) -> None:
        """
        Aplica uma operação ADD ou REMOVE a um registro TXT.

        Args:
            operation: Operação suportada pelo OCI DNS, `ADD` ou `REMOVE`.
            record: Registro TXT que será incluído ou removido.

        Raises:
            oci.exceptions.ServiceError: Quando o OCI DNS rejeita a operação.
            ValueError: Quando a operação não é aceita pelo OCI DNS.
        """

        record_operation = oci.dns.models.RecordOperation(
            operation=operation,
            domain=record.domain,
            rtype=record.rtype,
            rdata=record.rdata,
            ttl=record.ttl
        )

        patch_details = oci.dns.models.PatchZoneRecordsDetails(
            items=[record_operation]
        )

        self.oci_dns_client.patch_zone_records(
            self.settings.oci_dns_zone_id,
            patch_details
        )

    def _is_propagated(self, item: dict[str, Any]) -> bool:
        """
        Verifica se o valor TXT esperado aparece no DNS público.

        Args:
            item: Registro retornado por `create_challenge_records`.

        Returns:
            `True` quando o DNS público retorna o valor esperado; caso
            contrário, `False`.

        Raises:
            Não propaga erros de resolução DNS. Falhas transitórias são
                tratadas como ausência temporária do registro.
        """

        record = item['record']
        expected_value = record.rdata.strip('"')

        try:
            answers = self.resolver.resolve(record.domain, 'TXT')
        except (dns.exception.DNSException, OSError) as error:
            logger.warning(
                'Falha ao consultar TXT de %s no resolver %s: %s.',
                record.domain,
                getattr(self.resolver, 'nameservers', 'não informado'),
                error
            )
            return False

        for answer in answers:
            value = ''.join(
                chunk.decode('utf-8')
                for chunk in answer.strings
            )

            if value == expected_value:
                return True

        logger.debug(
            'O TXT de %s foi resolvido, mas ainda não contém o valor do '
            'desafio desta execução.',
            record.domain
        )
        return False


def get_dns_service(settings: Settings) -> DnsService:
    """
    Monta o serviço conectado à zona DNS da Function.

    Args:
        settings: Configurações validadas da Function.

    Returns:
        Serviço configurado para gerenciar registros TXT no OCI DNS.

    Raises:
        RuntimeError: Quando o Resource Principal não está disponível.
    """

    config, signer = get_oci_credentials()

    oci_dns_client = oci.dns.DnsClient(
        config=config,
        signer=signer
    )

    resolver = dns.resolver.Resolver(configure=False)
    resolver.nameservers = settings.dns_resolver_nameservers

    return DnsService(settings, oci_dns_client, resolver)
