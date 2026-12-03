# RFC 6901 JSON Pointer, used to point at the invalid member of a request body.
module JsonPointer
  def self.build(path)
    path.map { |token| "/#{token.to_s.gsub("~", "~0").gsub("/", "~1")}" }.join
  end
end
