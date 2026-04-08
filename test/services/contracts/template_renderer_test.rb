require "test_helper"

module Contracts
  class TemplateRendererTest < ActiveSupport::TestCase
    test "replaces known placeholders from contract context" do
      contract = contracts(:one)
      contract.title = "Services Agreement"

      content = "Client {{client.name}} from {{account.name}} - {{contract.title}}"
      rendered = TemplateRenderer.call(contract: contract, content: content)

      assert_equal "Client #{contract.client.name} from #{contract.account.name} - Services Agreement", rendered
    end

    test "keeps unknown placeholders intact" do
      rendered = TemplateRenderer.call(contract: contracts(:one), content: "Hello {{unknown.value}}")

      assert_equal "Hello {{unknown.value}}", rendered
    end
  end
end