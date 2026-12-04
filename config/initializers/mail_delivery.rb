# lib/mail_delivery is excluded from autoloading (see config/application.rb):
# the delivery method has to be registered while the app boots.
require Rails.root.join("lib/mail_delivery/log")

ActiveSupport.on_load(:action_mailer) do
  add_delivery_method :log, MailDelivery::Log
end
