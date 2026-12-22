#
# ocir/locals.tf
#

locals {
  pizza_service_repository_name        = "ocipizza/pizza-service"
  user_service_repository_name         = "ocipizza/user-service"
  admin_service_repository_name        = "ocipizza/admin-service"
  chatbot_service_repository_name      = "ocipizza/chatbot-service"
  delivery_service_repository_name     = "ocipizza/delivery-service"
  frontend_service_repository_name     = "ocipizza/frontend-service"
  notification_service_repository_name = "ocipizza/notification-service"
  order_service_repository_name        = "ocipizza/order-service"
  certificate_renewer_repository_name  = "ocipizza/fn-certificate-renewer"
}
