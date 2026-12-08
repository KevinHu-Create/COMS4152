Feature: Course analytics
  As an instructor
  I want to see how my class is using peer evaluations
  So that I can tell who still needs to evaluate and how presentations are scored

  Scenario: See participation, scores and who is behind
    Given I am signed in as an instructor
    And "Introduction to AI" has received evaluations
    And Dee is a student in the course
    When I click "Analytics"
    Then I should see "Course Analytics"
    And the "Evaluations" figure should be "2"
    And the "Participation" figure should be "67%"
    And the participation row for "Introduction to AI" should show "2 of 3 (67%)"
    And "Dee" should be listed as still to evaluate "Introduction to AI"

  Scenario: Read the usage curve as a table
    Given I am signed in as an instructor
    And "Introduction to AI" has received evaluations
    When I open the analytics page for the course
    And I click "Show table" in "Evaluations over time"
    Then the usage table should end with a running total of 2

  Scenario: Before anyone has evaluated
    Given I am signed in as an instructor
    And a presentation titled "Introduction to AI" exists
    When I open the analytics page for the course
    Then I should see "No evaluations yet. The usage curve appears after the first one."
    And I should see "Everyone is up to date."

  Scenario: Open analytics from the sidebar
    Given I am signed in as an instructor
    When I click "Course analytics"
    Then I should see "Course Analytics"

  Scenario: Students cannot see course analytics
    Given I am signed in as a student
    When I open the analytics page for the course
    Then I should see "Not authorized"
    And I should not see "Course analytics"
