Feature: Export results as CSV
  As an instructor
  I want to download evaluation results as a spreadsheet
  So that I can grade presentations and keep a record outside the app

  @download
  Scenario: Export one presentation's evaluations
    Given I am signed in as an instructor
    And "Introduction to AI" has received evaluations
    When I click "View Results" for "Introduction to AI"
    And I click "Export CSV"
    Then I should see "Downloaded introduction-to-ai-evaluations.csv."
    And the file "introduction-to-ai-evaluations.csv" should be downloaded with 2 evaluations
    And the downloaded file should include "Alice Johnson" with an overall score of 5

  @download
  Scenario: Export every evaluation in the course
    Given I am signed in as an instructor
    And "Introduction to AI" has received evaluations
    And "Database Design" was presented last week
    And "Sarah Kim" evaluated "Database Design"
    When I visit the presentation events page
    And I click "Export results"
    Then the file "coms4152-001-fall-2026-evaluations.csv" should be downloaded with 3 evaluations
    And the downloaded file should cover "Introduction to AI" and "Database Design"

  Scenario: Students cannot export results
    Given I am signed in as a student
    When I visit the presentation events page
    Then I should not see "Export results"
