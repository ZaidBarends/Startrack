require "bigdecimal"

class MoneyParser
  class << self
    def parse_decimal(value)
      return BigDecimal("0") if value.nil?
      return value.to_d if value.respond_to?(:to_d) && value.is_a?(Numeric)

      raw = value.to_s.strip
      return BigDecimal("0") if raw.empty?

      if scientific_notation?(raw)
        return BigDecimal(raw)
      end

      normalized = normalize_string(raw)
      return BigDecimal("0") if normalized.blank?

      BigDecimal(normalized)
    rescue ArgumentError
      BigDecimal("0")
    end

    private

    def scientific_notation?(text)
      text.match?(/\A[+-]?\d+(?:\.\d+)?[eE][+-]?\d+\z/)
    end

    def normalize_string(raw)
      text = raw.strip
      return "" if text.empty?

      text = text.gsub(/\s+/, "")
      text = text.gsub(/[^0-9,\.\-]/, "")
      return "" if text.empty?

      last_comma = text.rindex(",")
      last_dot = text.rindex(".")

      decimal_separator = if last_comma && last_dot
        last_comma > last_dot ? "," : "."
      elsif last_comma
        ","
      elsif last_dot
        "."
      end

      normalized = text
      if decimal_separator == ","
        normalized = normalized.delete(".")
        normalized = normalized.tr(",", ".")
      elsif decimal_separator == "."
        normalized = normalized.delete(",")
      else
        normalized = normalized.delete(",.")
      end

      normalized.sub(/(?!^)\-/, "")
    end
  end
end
