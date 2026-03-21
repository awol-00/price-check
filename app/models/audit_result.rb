class AuditResult < ApplicationRecord
  belongs_to :audit

  validates :url, presence: true
  validates :status, inclusion: { in: %w[clean warning flagged pending] }

  def parsed_issues
    return [] if issues.blank?
    JSON.parse(issues)
  rescue JSON::ParserError
    []
  end
end
