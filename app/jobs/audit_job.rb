class AuditJob < ApplicationJob
  queue_as :default

  def perform(audit_id)
    audit = Audit.find(audit_id)
    audit.update!(status: "running")
    broadcast_progress(audit)

    # Step 1: Crawl for VDP URLs
    crawler = SiteCrawler.new(audit)
    vdp_urls = crawler.crawl

    if vdp_urls.empty?
      audit.update!(status: "failed", total_count: 0)
      broadcast_progress(audit)
      return
    end

    audit.update!(total_count: vdp_urls.size)
    broadcast_progress(audit)

    # Step 2: Process in batches of 10
    checker = ComplianceChecker.new

    vdp_urls.each_slice(10) do |batch|
      threads = batch.map do |url|
        Thread.new do
          process_url(audit, url, checker)
        end
      end

      threads.each(&:join)

      # Update progress after each batch
      audit.reload
      audit.update!(checked_count: audit.audit_results.count)
      broadcast_progress(audit)
    end

    # Step 3: Complete
    audit.update!(status: "complete", checked_count: audit.audit_results.count)
    broadcast_progress(audit)
    broadcast_results(audit)

    # Step 4: Send email
    AuditMailer.report_complete(audit).deliver_later
  rescue StandardError => e
    Rails.logger.error("AuditJob failed: #{e.message}\n#{e.backtrace.first(5).join("\n")}")
    audit&.update!(status: "failed")
    broadcast_progress(audit) if audit
  end

  private

  def process_url(audit, url, checker)
    content = PageFetcher.fetch(url)

    if content.nil?
      audit.audit_results.create!(
        url: url,
        vehicle_title: "Could not fetch page",
        status: "warning",
        issues: [{ "category" => "FETCH ERROR", "explanation" => "Could not retrieve this page for analysis.", "trigger" => "N/A" }].to_json,
        raw_content: ""
      )
      return
    end

    result = checker.check(content)

    audit.audit_results.create!(
      url: url,
      vehicle_title: result[:vehicle_title],
      status: result[:status],
      issues: result[:issues].to_json,
      raw_content: content.truncate(50_000)
    )
  rescue StandardError => e
    Rails.logger.error("Failed to process #{url}: #{e.message}")
    audit.audit_results.create!(
      url: url,
      vehicle_title: "Error",
      status: "warning",
      issues: [{ "category" => "PROCESSING ERROR", "explanation" => "An error occurred while processing this page: #{e.message}", "trigger" => "N/A" }].to_json,
      raw_content: ""
    )
  end

  def broadcast_progress(audit)
    Turbo::StreamsChannel.broadcast_replace_to(
      "audit_#{audit.id}",
      target: "audit_header",
      partial: "audits/header",
      locals: { audit: audit }
    )
    Turbo::StreamsChannel.broadcast_replace_to(
      "audit_#{audit.id}",
      target: "audit_progress",
      partial: "audits/progress",
      locals: { audit: audit }
    )
  end

  def broadcast_results(audit)
    Turbo::StreamsChannel.broadcast_replace_to(
      "audit_#{audit.id}",
      target: "audit_report",
      partial: "audits/report",
      locals: { audit: audit }
    )
  end
end
