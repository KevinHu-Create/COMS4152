require "rails_helper"
require "csv"

RSpec.describe ResultsCsv do
  let(:course) { create(:course, course_code: "COMS4152", section: "001") }
  let(:presenter) { create(:user, name: "Kevin Hu") }
  let(:alice) { create(:user, name: "Alice Johnson", email: "alice@example.com") }
  let(:bob) { create(:user, name: "Bob Lee") }
  let(:presentation) do
    create(:presentation, course: course, title: "Team Demo", presentation_date: Date.new(2026, 11, 9), presenters: [presenter])
  end

  def rows(csv)
    CSV.parse(csv, headers: true)
  end

  describe ".for_presentation" do
    it "has a header row and one row per evaluation" do
      create(:evaluation, presentation: presentation, evaluator: alice, overall_score: 5, comments: "Great pacing")
      create(:evaluation, presentation: presentation, evaluator: bob, overall_score: 3, comments: nil)

      table = rows(described_class.for_presentation(presentation))
      expect(table.headers).to eq(described_class::HEADERS)
      expect(table.size).to eq(2)

      alice_row = table.find { |r| r["Evaluator"] == "Alice Johnson" }
      expect(alice_row.to_h).to include(
        "Course" => "COMS4152-001", "Presentation" => "Team Demo", "Date" => "2026-11-09",
        "Presenters" => "Kevin Hu", "Evaluator email" => "alice@example.com",
        "Overall" => "5", "Comments" => "Great pacing"
      )
    end

    it "is just the header when nobody has evaluated yet" do
      table = rows(described_class.for_presentation(presentation))
      expect(table.headers).to eq(described_class::HEADERS)
      expect(table.size).to eq(0)
    end

    it "keeps commas, quotes and new lines in comments intact" do
      comment = %(Clear, "well paced"\nslides)
      create(:evaluation, presentation: presentation, evaluator: alice, comments: comment)
      expect(rows(described_class.for_presentation(presentation)).first["Comments"]).to eq(comment)
    end

    it "lists every presenter of a group presentation" do
      group = create(:presentation, course: course, presenters: [presenter, bob])
      create(:evaluation, presentation: group, evaluator: alice)
      presenters = rows(described_class.for_presentation(group)).first["Presenters"].split("; ")
      expect(presenters).to contain_exactly("Kevin Hu", "Bob Lee")
    end
  end

  describe ".for_course" do
    it "covers every presentation in the course, oldest first, and nothing from other courses" do
      later = create(:presentation, course: course, title: "Later Talk", presentation_date: Date.new(2026, 11, 16))
      create(:evaluation, presentation: later, evaluator: alice)
      create(:evaluation, presentation: presentation, evaluator: alice)
      create(:evaluation, evaluator: alice) # another course

      table = rows(described_class.for_course(course))
      expect(table.map { |r| r["Presentation"] }).to eq(["Team Demo", "Later Talk"])
    end
  end

  describe "spreadsheet formula protection" do
    %w[= + - @].each do |start|
      it "neutralises text starting with #{start}" do
        expect(described_class.safe("#{start}SUM(A1:A9)")).to eq("'#{start}SUM(A1:A9)")
      end
    end

    it "leaves ordinary text and numbers alone" do
      expect(described_class.safe("Nice work")).to eq("Nice work")
      expect(described_class.safe(5)).to eq(5)
      expect(described_class.safe(nil)).to be_nil
    end

    it "applies to comments in the file" do
      create(:evaluation, presentation: presentation, evaluator: alice, comments: "=HYPERLINK(\"http://x\")")
      expect(rows(described_class.for_presentation(presentation)).first["Comments"]).to start_with("'=")
    end
  end

  describe ".filename" do
    it "makes a safe file name" do
      expect(described_class.filename("COMS4152", "001", "Fall 2026")).to eq("coms4152-001-fall-2026-evaluations.csv")
      expect(described_class.filename("Team Demo: Part 1/2")).to eq("team-demo-part-1-2-evaluations.csv")
    end

    it "falls back when nothing usable is given" do
      expect(described_class.filename(nil, "???")).to eq("results-evaluations.csv")
    end
  end
end
