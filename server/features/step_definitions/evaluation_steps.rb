SCORE_CATEGORIES = [
  "Clarity of explanation",
  "Organization of presentation",
  "Delivery & engagement",
  "Overall quality"
].freeze

# Each category is a fieldset of 1-5 radio buttons styled as a segmented control.
def choose_score(category, score)
  find("fieldset", text: category).find("label", exact_text: score.to_s).click
end

Given("I am viewing the evaluation form for {string}") do |title|
  @presentation = presentation_titled(title)
  visit "/evaluation/#{@presentation.presentation_id}"
  expect(page).to have_css("h1", text: title)
  expect(page).to have_content("Submit Evaluation")
end

Given("I am not a presenter for this presentation") do
  expect(@presentation.presenter?(@me)).to be false
end

Given("I have not evaluated this presentation before") do
  expect(Evaluation.exists?(presentation: @presentation, evaluator: @me)).to be false
end

Given("I am a presenter for {string}") do |title|
  @presentation = presentation_titled(title, presenters: [@me])
end

Given("I have already evaluated {string}") do |title|
  @presentation = presentation_titled(title)
  create(:evaluation, presentation: @presentation, evaluator: @me)
end

When("I select the following scores:") do |table|
  table.hashes.each { |row| choose_score(row["Category"], row["Score"]) }
end

When("I give every category a score of {int}") do |score|
  SCORE_CATEGORIES.each { |category| choose_score(category, score) }
end

When("I enter {string} as my comment") do |comment|
  find("textarea").set(comment)
end

Then("my evaluation should be saved with an overall score of {int}") do |score|
  evaluation = Evaluation.find_by!(presentation: @presentation, evaluator: @me)
  expect(evaluation.overall_score).to eq(score)
  expect(evaluation.comments).to eq("Clear explanations and helpful examples.")
end

Then("no evaluation should have been saved") do
  expect(@presentation.evaluations.count).to eq(0)
end

Given("{string} was presented last week and its evaluations closed yesterday") do |title|
  presentation = presentation_titled(title, date: Date.current - 7)
  presentation.update_column(:evaluation_deadline, 1.day.ago)
end

Given("I evaluated {string} before it closed") do |title|
  presentation = Presentation.find_by!(title: title)
  # Written directly: the evaluation predates the deadline that now blocks changes.
  evaluation = build(:evaluation, presentation: presentation, evaluator: @me)
  evaluation.save!(validate: false)
end

Then("the {string} score should already be {int}") do |category, score|
  radio = find("fieldset", text: category).find("input[type=radio][value='#{score}']", visible: :all)
  expect(radio).to be_checked
end

Then("my evaluation of {string} should have an overall score of {int}") do |title, score|
  evaluations = Evaluation.where(presentation: Presentation.find_by!(title: title), evaluator: @me)
  expect(evaluations.count).to eq(1)
  expect(evaluations.first.overall_score).to eq(score)
end
