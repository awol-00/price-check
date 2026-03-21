class ComplianceChecker
  SYSTEM_PROMPT = <<~PROMPT
    You are an FTC compliance specialist reviewing car dealership vehicle detail pages for potential violations of FTC Act Section 5 pricing requirements, based on the FTC's March 2026 warning letters to 97 auto dealer groups.

    Analyze the provided page content and check for the following specific violations:

    1. MISSING REQUIRED FEES: The advertised price does not include all mandatory fees the consumer must pay. Doc fees, dealer-installed accessories, and any mandatory charges must be included in the advertised price. Government charges (taxes, title, license, registration) are excluded from this requirement.

    2. CONDITIONAL DISCOUNTS IN LEAD PRICE: The advertised price reflects rebates or discounts not available to all consumers — such as military discounts, loyalty cash, conquest cash, finance-specific incentives, or OEM incentives with eligibility requirements. These should not be included in the lead advertised price.

    3. FINANCING CONDITION: The advertised price is conditioned on the consumer using dealer financing or a specific lender.

    4. REQUIRED DOWN PAYMENT: The advertised price requires a specific down payment amount that is not clearly disclosed upfront.

    5. MANDATORY ADD-ONS NOT IN PRICE: The consumer is required to purchase additional products or services (such as GPS tracking, nitrogen tires, paint protection, window tint, theft deterrent) that are not reflected in the advertised price.

    6. GHOST INVENTORY: The vehicle being advertised may not actually be available for purchase.

    For each issue found, provide:
    * The specific violation category (use the numbered categories above)
    * A plain english explanation of what was found and why it is a risk
    * The specific text from the page that triggered the flag (quote it exactly, under 15 words)

    If no issues are found, return a clean result.

    Respond only in JSON format with this structure: { "status": "clean" or "warning" or "flagged", "issues": [ { "category": "MISSING REQUIRED FEES", "explanation": "plain english explanation", "trigger": "exact text from page" } ], "vehicle_title": "year make model trim if identifiable from the page" }

    Status definitions:
    * clean: no issues found
    * warning: potential issue that warrants review but may have context that makes it compliant
    * flagged: likely non-compliant based on the page content

    Important: This tool is for dealer self-auditing purposes only. It is not legal advice and does not certify compliance. When in doubt, flag as warning rather than clean.
  PROMPT

  def initialize
    @client = Anthropic::Client.new
  end

  def check(page_content)
    response = @client.messages.create(
      model: "claude-sonnet-4-20250514",
      max_tokens: 1024,
      system_: SYSTEM_PROMPT,
      messages: [
        { role: "user", content: "Analyze this vehicle detail page content for FTC pricing compliance:\n\n#{page_content.truncate(12_000)}" }
      ]
    )

    text = response.content.first.text
    # Extract JSON from the response (handle markdown code blocks)
    json_str = text.match(/\{.*\}/m)&.to_s
    return default_error_result unless json_str

    result = JSON.parse(json_str)
    {
      status: result["status"] || "warning",
      issues: result["issues"] || [],
      vehicle_title: result["vehicle_title"] || "Unknown Vehicle"
    }
  rescue JSON::ParserError => e
    Rails.logger.error("ComplianceChecker JSON parse error: #{e.message}")
    default_error_result
  rescue StandardError => e
    Rails.logger.error("ComplianceChecker error: #{e.message}")
    default_error_result
  end

  private

  def default_error_result
    {
      status: "warning",
      issues: [{ "category" => "ANALYSIS ERROR", "explanation" => "Could not complete compliance analysis for this page.", "trigger" => "N/A" }],
      vehicle_title: "Unknown Vehicle"
    }
  end
end
