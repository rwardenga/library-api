module MailDelivery
  # ActionMailer delivery method that logs the email instead of sending it.
  # The task asks for no real emails: the payload in the log is the proof of delivery.
  class Log
    attr_reader :settings

    def initialize(settings = {})
      @settings = settings
    end

    def deliver!(mail)
      body = (mail.text_part || mail).body.decoded.strip

      logger.info(<<~LOG.strip)
        [MailDelivery::Log] Email not sent, logged instead:
        From: #{Array(mail.from).join(", ")}
        To: #{Array(mail.to).join(", ")}
        Subject: #{mail.subject}

        #{body}
      LOG
    end

    private

    def logger = settings.fetch(:logger) { Rails.logger }
  end
end
