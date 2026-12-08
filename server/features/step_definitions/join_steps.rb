When("I choose to join a course") do
  within("main") { click_on "Join a course" }
end

When("I open the join page") do
  visit "/courses/join"
end

When("I enter the course's invite code") do
  code = course.reload.join_code
  fill_in "Invite code", with: "#{code[0, 4]}-#{code[4, 4]}"
end

When("I enter the course's invite code in lower case without the dash") do
  fill_in "Invite code", with: course.reload.join_code.downcase
end

Then("I should be a student in the course") do
  expect(page).to have_css("h1", text: "Presentation Events")
  expect(course.role_for(@me)).to eq("student")
end

Then("I should see the course's invite code") do
  @old_code = course.reload.join_code
  expect(find("[data-testid='invite-code']")).to have_text("#{@old_code[0, 4]}-#{@old_code[4, 4]}")
end

When("I make a new invite code") do
  accept_confirm("Make a new invite code? The current code will stop working.") { click_on "New code" }
  expect(page).to have_content("New invite code created.")
end

Then("the invite code on the page should change") do
  new_code = course.reload.join_code
  expect(new_code).not_to eq(@old_code)
  expect(find("[data-testid='invite-code']")).to have_text("#{new_code[0, 4]}-#{new_code[4, 4]}")
end

Then("the old invite code should no longer work") do
  expect(Course.find_by_join_code(@old_code)).to be_nil
end
