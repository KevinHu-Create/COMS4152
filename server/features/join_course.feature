Feature: Join a course with an invite code
  As a student
  I want to join my course with the code my instructor shares
  So that I do not have to wait for the instructor to add me by hand

  Scenario: Join a course with its invite code
    Given "Jordan Lee" has an account with the email "jordan@example.com"
    And I am signed in as "jordan@example.com"
    When I choose to join a course
    And I enter the course's invite code
    And I click "Join Course"
    Then I should see "You joined COMS4152-001: Engineering SaaS (Fall 2026)."
    And I should be a student in the course

  Scenario: The code works in lower case and without the dash
    Given "Jordan Lee" has an account with the email "jordan@example.com"
    And I am signed in as "jordan@example.com"
    When I choose to join a course
    And I enter the course's invite code in lower case without the dash
    And I click "Join Course"
    Then I should be a student in the course

  Scenario: A wrong code is rejected
    Given "Jordan Lee" has an account with the email "jordan@example.com"
    And I am signed in as "jordan@example.com"
    When I choose to join a course
    And I fill in "Invite code" with "ZZZZ-9999"
    And I click "Join Course"
    Then I should see "No course matches that invite code"

  Scenario: Joining a course I am already in
    Given I am signed in as a student
    When I open the join page
    And I enter the course's invite code
    And I click "Join Course"
    Then I should see "You are already in COMS4152-001"

  Scenario: The instructor shares and replaces the code
    Given I am signed in as an instructor
    When I click "Manage Members"
    Then I should see the course's invite code
    When I make a new invite code
    Then the invite code on the page should change
    And the old invite code should no longer work

  Scenario: Students do not see the invite code
    Given I am signed in as a student
    When I open the members page for the course
    Then I should not see "Invite code"
