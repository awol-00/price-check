class PageFetcher
  USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"

  def self.fetch(url)
    uri = URI.parse(url)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = (uri.scheme == "https")
    http.open_timeout = 10
    http.read_timeout = 15

    request = Net::HTTP::Get.new(uri)
    request["User-Agent"] = USER_AGENT
    request["Accept"] = "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8"

    response = http.request(request)

    if response.is_a?(Net::HTTPRedirection) && response["location"]
      return fetch(response["location"])
    end

    return nil unless response.is_a?(Net::HTTPSuccess)

    extract_text(response.body)
  rescue StandardError => e
    Rails.logger.warn("PageFetcher failed for #{url}: #{e.message}")
    nil
  end

  def self.extract_text(html)
    doc = Nokogiri::HTML(html)

    # Remove script, style, nav, footer, header elements
    doc.css("script, style, noscript, nav, footer, header, iframe, svg").each(&:remove)

    # Get visible text
    text = doc.css("body").text
    # Normalize whitespace
    text.gsub(/\s+/, " ").strip
  end
end
