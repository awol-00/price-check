class AuditsController < ApplicationController
  def index
  end

  def create
    domain = normalize_domain(params[:domain])

    # Rate limiting: one audit per domain per 24 hours
    existing = Audit.recent_for_domain(domain).first
    if existing
      redirect_to audit_path(existing), notice: "A recent audit exists for this domain. Showing previous results."
      return
    end

    @audit = Audit.new(
      domain: domain,
      dealer_name: params[:dealer_name],
      email: params[:email],
      status: "pending"
    )

    if @audit.save
      AuditJob.perform_later(@audit.id)
      redirect_to audit_path(@audit)
    else
      flash.now[:alert] = @audit.errors.full_messages.join(", ")
      render :index, status: :unprocessable_entity
    end
  end

  def show
    @audit = Audit.find(params[:id])
  end

  private

  def normalize_domain(domain)
    return "" if domain.blank?
    domain.strip.downcase.gsub(%r{\Ahttps?://}, "").gsub(%r{/\z}, "")
  end
end
