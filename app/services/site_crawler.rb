class SiteCrawler
  USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
  MAX_URLS = 200

  VDP_PATTERNS = %w[
    /vehicle/
    /inventory/
    /new/
    /used/
    /vdp/
    /certified/
    /pre-owned/
    /detail/
    /listing/
    /car/
    /truck/
    /suv/
  ].freeze

  def initialize(audit)
    @audit = audit
    @base_url = audit.base_url
  end

  def crawl
    urls = Set.new

    # Try sitemap first
    sitemap_urls = fetch_sitemap_urls
    urls.merge(sitemap_urls)

    # If sitemap didn't yield enough, crawl homepage for links
    if urls.size < 10
      homepage_urls = crawl_homepage
      urls.merge(homepage_urls)
    end

    # Filter to VDP URLs only
    vdp_urls = urls.select { |url| vdp_url?(url) }

    # Deduplicate and cap
    vdp_urls.uniq.first(MAX_URLS)
  end

  private

  def fetch_sitemap_urls
    urls = Set.new

    ["/sitemap.xml", "/sitemap_index.xml"].each do |path|
      begin
        response = fetch_page("#{@base_url}#{path}")
        next unless response

        doc = Nokogiri::XML(response)
        doc.remove_namespaces!

        # Handle sitemap index (contains other sitemaps)
        doc.css("sitemap loc").each do |loc|
          sub_response = fetch_page(loc.text.strip)
          next unless sub_response
          sub_doc = Nokogiri::XML(sub_response)
          sub_doc.remove_namespaces!
          sub_doc.css("url loc").each { |l| urls << l.text.strip }
        end

        # Handle regular sitemap
        doc.css("url loc").each { |loc| urls << loc.text.strip }
      rescue StandardError => e
        Rails.logger.warn("Sitemap fetch failed for #{path}: #{e.message}")
      end
    end

    urls
  end

  def crawl_homepage
    urls = Set.new

    begin
      response = fetch_page(@base_url)
      return urls unless response

      doc = Nokogiri::HTML(response)
      doc.css("a[href]").each do |link|
        href = link["href"].to_s.strip
        next if href.empty? || href.start_with?("#", "mailto:", "tel:", "javascript:")

        absolute = make_absolute(href)
        urls << absolute if absolute && same_domain?(absolute)
      end
    rescue StandardError => e
      Rails.logger.warn("Homepage crawl failed: #{e.message}")
    end

    urls
  end

  def vdp_url?(url)
    path = URI.parse(url).path.to_s.downcase
    VDP_PATTERNS.any? { |pattern| path.include?(pattern) } &&
      !path.end_with?("/") || path.match?(%r{/\d+}) # Likely a detail page with an ID
  rescue URI::InvalidURIError
    false
  end

  def fetch_page(url)
    uri = URI.parse(url)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = (uri.scheme == "https")
    http.open_timeout = 10
    http.read_timeout = 15

    request = Net::HTTP::Get.new(uri)
    request["User-Agent"] = USER_AGENT
    request["Accept"] = "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8"

    response = http.request(request)

    if response.is_a?(Net::HTTPRedirection)
      redirect_url = response["location"]
      redirect_url = make_absolute(redirect_url) if redirect_url && !redirect_url.start_with?("http")
      return fetch_page(redirect_url) if redirect_url
    end

    response.body if response.is_a?(Net::HTTPSuccess)
  rescue StandardError => e
    Rails.logger.warn("Failed to fetch #{url}: #{e.message}")
    nil
  end

  def make_absolute(href)
    return href if href.start_with?("http")
    URI.join(@base_url, href).to_s
  rescue URI::InvalidURIError
    nil
  end

  def same_domain?(url)
    URI.parse(url).host == URI.parse(@base_url).host
  rescue URI::InvalidURIError
    false
  end
end
