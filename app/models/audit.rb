class Audit < ApplicationRecord
  has_many :audit_results, dependent: :destroy

  validates :domain, presence: true
  validates :dealer_name, presence: true
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :status, inclusion: { in: %w[pending running complete failed] }

  scope :recent_for_domain, ->(domain) {
    where(domain: domain)
      .where("created_at > ?", 24.hours.ago)
      .order(created_at: :desc)
  }

  def normalized_domain
    domain.strip.downcase.gsub(%r{\Ahttps?://}, "").gsub(%r{/\z}, "")
  end

  def base_url
    "https://#{normalized_domain}"
  end

  def compliance_score
    return 0 if audit_results.empty?
    clean = audit_results.where(status: "clean").count
    (clean.to_f / audit_results.count * 100).round(1)
  end

  def clean_count
    audit_results.where(status: "clean").count
  end

  def warning_count
    audit_results.where(status: "warning").count
  end

  def flagged_count
    audit_results.where(status: "flagged").count
  end

  def progress_percentage
    return 0 if total_count.zero?
    (checked_count.to_f / total_count * 100).round
  end
end
