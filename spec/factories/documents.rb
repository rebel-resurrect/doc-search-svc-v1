FactoryBot.define do
  factory :document do
    title { Faker::Lorem.sentence }
    content { Faker::Lorem.paragraph(sentence_count: 10) }
    tenant_id { "tenant_#{Faker::Number.number(digits: 5)}" }
    metadata { {} }
  end
end
