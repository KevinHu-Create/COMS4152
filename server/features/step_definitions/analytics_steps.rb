When("I open the analytics page for the course") do
  visit "/courses/#{course.course_id}/analytics"
end

When("I click {string} in {string}") do |button, section_title|
  find("section", text: section_title).click_on(button)
end

Then("the {string} figure should be {string}") do |label, value|
  expect(page).to have_css("p", exact_text: label)
  expect(value_below(label)).to eq(value)
end

Then("the participation row for {string} should show {string}") do |title, text|
  expect(find("[data-testid='participation-row']", text: title)).to have_content(text)
end

Then("{string} should be listed as still to evaluate {string}") do |name, title|
  expect(find("[data-testid='owed-row']", text: title)).to have_content(name)
end

Then("the usage table should end with a running total of {int}") do |total|
  table = find("table[aria-label='Evaluations per day']")
  expect(table.all("tbody tr").last.all("td").last).to have_text(total.to_s, exact: true)
end
