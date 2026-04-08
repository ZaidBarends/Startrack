module ApplicationHelper
	def money(amount, currency: "ZAR")
		number_to_currency(
			amount.to_d,
			unit: currency_symbol_for(currency),
			precision: 2,
			separator: ".",
			delimiter: ",",
			format: "%u%n"
		)
	end

	def currency_symbol_for(code)
		case code.to_s.upcase
		when "ZAR"
			"R"
		when "USD"
			"$"
		when "EUR"
			"EUR "
		when "GBP"
			"GBP "
		else
			"#{code.to_s.upcase} "
		end
	end
end
