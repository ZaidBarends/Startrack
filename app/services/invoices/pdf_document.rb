module Invoices
  class PdfDocument < ApplicationService
    def initialize(invoice:)
      @invoice = invoice
    end

    def call
      Prawn::Document.new(page_size: "A4", margin: 40) do |pdf|
        render_header(pdf)
        render_billing_details(pdf)
        render_line_items(pdf)
        render_totals(pdf)
      end.render
    end

    private

    def render_header(pdf)
      pdf.font_size 24
      pdf.text "INVOICE", style: :bold
      pdf.move_down 12

      pdf.font_size 10
      pdf.text "From: #{@invoice.account.name}", style: :bold
      pdf.text "Invoice Number: #{@invoice.number}"
      pdf.text "Issue Date: #{display_date(@invoice.issue_date)}"
      pdf.text "Due Date: #{display_date(@invoice.due_date)}"
      pdf.text "Status: #{@invoice.status.to_s.upcase}"
      pdf.text "Payment Status: #{@invoice.payment_status.to_s.upcase}"
      pdf.stroke_horizontal_rule
      pdf.move_down 14
    end

    def render_billing_details(pdf)
      pdf.font_size 12
      pdf.text "Bill To", style: :bold
      pdf.move_down 4
      pdf.font_size 10
      pdf.text @invoice.client.name.to_s
      pdf.text @invoice.client.company_name.to_s if @invoice.client.company_name.present?
      pdf.text @invoice.client.email.to_s if @invoice.client.email.present?
      pdf.text @invoice.client.phone.to_s if @invoice.client.phone.present?
      pdf.move_down 14
    end

    def render_line_items(pdf)
      pdf.font_size 12
      pdf.text "Line Items", style: :bold
      pdf.move_down 8

      draw_table_header(pdf)

      if @invoice.invoice_line_items.empty?
        pdf.font_size 10
        pdf.text "No line items"
        pdf.move_down 10
        return
      end

      @invoice.invoice_line_items.each do |line_item|
        start_new_page_if_needed(pdf)
        draw_line_item_row(pdf, line_item)
      end

      pdf.move_down 10
      pdf.stroke_horizontal_rule
      pdf.move_down 12
    end

    def render_totals(pdf)
      right_x = pdf.bounds.width * 0.55
      box_width = pdf.bounds.width - right_x

      pdf.bounding_box([right_x, pdf.cursor], width: box_width) do
        pdf.font_size 10
        pdf.text "Subtotal: #{formatted_currency(@invoice.subtotal_amount)}", align: :right
        pdf.text "Tax: #{formatted_currency(@invoice.tax_amount)}", align: :right
        pdf.text "Discount: -#{formatted_currency(@invoice.discount_amount)}", align: :right
        pdf.move_down 4
        pdf.stroke_horizontal_rule
        pdf.move_down 4
        pdf.font_size 12
        pdf.text "Total: #{formatted_currency(@invoice.total_amount)}", align: :right, style: :bold
      end
    end

    def draw_table_header(pdf)
      pdf.font_size 9
      row_top = pdf.cursor
      pdf.draw_text "Description", at: [0, row_top]
      pdf.draw_text "Qty", at: [320, row_top]
      pdf.draw_text "Unit", at: [370, row_top]
      pdf.draw_text "Line Total", at: [450, row_top]
      pdf.move_down 12
      pdf.stroke_horizontal_rule
      pdf.move_down 8
    end

    def draw_line_item_row(pdf, line_item)
      pdf.font_size 9
      row_top = pdf.cursor
      description_width = 300
      description_text = line_item.description.to_s

      description_height = pdf.height_of(description_text, width: description_width)
      row_height = [description_height, 12].max + 6

      pdf.bounding_box([0, row_top], width: description_width, height: row_height) do
        pdf.text description_text
      end

      pdf.draw_text line_item.quantity.to_s("F"), at: [320, row_top - 1]
      pdf.draw_text formatted_currency(line_item.unit_price_amount), at: [370, row_top - 1]
      pdf.draw_text formatted_currency(line_item.line_total_amount), at: [450, row_top - 1]

      pdf.move_down row_height
      pdf.stroke_horizontal_rule
      pdf.move_down 6
    end

    def start_new_page_if_needed(pdf)
      return unless pdf.cursor < 90

      pdf.start_new_page
      draw_table_header(pdf)
    end

    def display_date(value)
      value&.strftime("%Y-%m-%d") || "-"
    end

    def formatted_currency(amount)
      "#{currency_symbol}#{format("%.2f", amount.to_d)}"
    end

    def currency_symbol
      case @invoice.currency.to_s.upcase
      when "ZAR" then "R"
      when "USD" then "$"
      when "EUR" then "€"
      when "GBP" then "£"
      else "#{@invoice.currency.to_s.upcase} "
      end
    end
  end
end