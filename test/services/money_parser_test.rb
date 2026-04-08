require "test_helper"

class MoneyParserTest < ActiveSupport::TestCase
  test "parses scientific notation from BigDecimal string format" do
    assert_equal BigDecimal("10.5"), MoneyParser.parse_decimal("0.105e2")
    assert_equal BigDecimal("250"), MoneyParser.parse_decimal("0.25e3")
  end

  test "parses localized decimal formats" do
    assert_equal BigDecimal("1234.56"), MoneyParser.parse_decimal("1,234.56")
    assert_equal BigDecimal("1234.56"), MoneyParser.parse_decimal("1.234,56")
  end
end
