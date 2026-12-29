# WAF regional

Este módulo cria uma política OCI Web Application Firewall regional para a
aplicação OCI Pizza. A política permite as requisições por padrão e bloqueia
qualquer caminho iniciado por `/health`, retornando HTTP 404 em HTML antes que
a requisição alcance os pods do OKE.

O OCID retornado por `policy_id` é aplicado à `IngressClass` pelo pipeline do
OCI Native Ingress através da anotação
`oci-native-ingress.oraclecloud.com/waf-policy-ocid`.
