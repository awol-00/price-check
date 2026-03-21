class AuditMailer < ApplicationMailer
  def report_complete(audit)
    @audit = audit
    @report_url = audit_url(audit, host: ENV.fetch("APP_HOST", "localhost:3000"))

    mail(
      to: audit.email,
      subject: "PriceCheck Compliance Report — #{audit.dealer_name}"
    )
  end
end
