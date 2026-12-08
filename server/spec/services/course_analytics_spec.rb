require "rails_helper"

RSpec.describe CourseAnalytics do
  let(:today) { Date.new(2026, 12, 7) }
  let(:course) { create(:course) }
  let(:ta) { create(:user, :ta, name: "Tina TA") }
  let(:students) { %w[Ann Ben Cal Dee].map { |n| create(:user, name: n) } }
  let(:ann) { students[0] }
  let(:ben) { students[1] }
  let(:cal) { students[2] }
  let(:dee) { students[3] }

  before do
    travel_to Time.zone.local(2026, 12, 7, 12)
    students.each { |s| create(:course_membership, course: course, user: s) }
    create(:course_membership, course: course, user: ta, role_in_course: "ta")
  end

  after { travel_back }

  def evaluate(presentation, student, overall:, on:)
    create(:evaluation, presentation: presentation, evaluator: student, overall_score: overall,
                        submitted_at: Time.zone.local(on.year, on.month, on.day, 10))
  end

  subject(:data) { described_class.new(course, today: today).to_h }

  context "with a few presentations" do
    let!(:talk1) { create(:presentation, course: course, title: "Talk 1", presentation_date: Date.new(2026, 12, 1), presenters: [ann]) }
    let!(:talk2) { create(:presentation, course: course, title: "Talk 2", presentation_date: Date.new(2026, 12, 3), presenters: [ben]) }
    let!(:future) { create(:presentation, course: course, title: "Next week", presentation_date: Date.new(2026, 12, 14)) }

    before do
      evaluate(talk1, ben, overall: 5, on: Date.new(2026, 12, 1))
      evaluate(talk1, cal, overall: 4, on: Date.new(2026, 12, 1))
      evaluate(talk1, dee, overall: 3, on: Date.new(2026, 12, 2))
      evaluate(talk2, ann, overall: 4, on: Date.new(2026, 12, 4))
      evaluate(talk2, ta, overall: 2, on: Date.new(2026, 12, 4)) # TA: counted as an evaluation, not participation
    end

    it "totals students, presentations and evaluations" do
      expect(data[:totals]).to include(students: 4, presentations: 3, held: 2, evaluations: 5)
    end

    it "measures participation over held presentations, among eligible students only" do
      # Talk 1: 3 of 3 eligible (Ann presents). Talk 2: 1 of 3 eligible (Ben presents). 4 / 6.
      expect(data[:totals][:participation_rate]).to eq(0.6667)
    end

    it "averages every overall score" do
      expect(data[:totals][:average_overall]).to eq(3.6)
    end

    it "builds a daily usage curve with a running total up to today" do
      expect(data[:timeline].first).to eq(date: "2026-12-01", count: 2, cumulative: 2)
      expect(data[:timeline].map { |d| d[:count] }).to eq([2, 1, 0, 2, 0, 0, 0])
      expect(data[:timeline].last).to eq(date: "2026-12-07", count: 0, cumulative: 5)
    end

    it "reports each presentation's participation and average" do
      rows = data[:presentations].index_by { |r| r[:title] }
      expect(rows["Talk 1"]).to include(evaluated: 3, eligible: 3, participation_rate: 1.0, average_overall: 4.0, held: true)
      expect(rows["Talk 2"]).to include(evaluations: 2, evaluated: 1, eligible: 3, participation_rate: 0.3333)
      expect(rows["Next week"]).to include(held: false, evaluations: 0, average_overall: nil)
    end

    it "lists the presentations oldest first" do
      expect(data[:presentations].map { |r| r[:title] }).to eq(["Talk 1", "Talk 2", "Next week"])
    end

    it "counts overall scores from 1 to 5" do
      expect(data[:score_distribution]).to eq(
        [{ score: 1, count: 0 }, { score: 2, count: 1 }, { score: 3, count: 1 }, { score: 4, count: 2 }, { score: 5, count: 1 }]
      )
    end

    it "names the students who still owe an evaluation of a held presentation" do
      expect(data[:still_to_evaluate].size).to eq(1)
      owed = data[:still_to_evaluate].first
      expect(owed).to include(title: "Talk 2", evaluations_closed: false)
      expect(owed[:students].map { |s| s[:name] }).to eq(%w[Cal Dee])
    end

    it "keeps extending the curve to a later last evaluation" do
      evaluate(talk2, cal, overall: 5, on: Date.new(2026, 12, 9))
      expect(described_class.new(course, today: today).to_h[:timeline].last).to include(date: "2026-12-09", cumulative: 6)
    end
  end

  context "with nothing yet" do
    it "returns empty sections and no rates" do
      expect(data[:totals]).to include(evaluations: 0, participation_rate: nil, average_overall: nil)
      expect(data[:timeline]).to eq([])
      expect(data[:still_to_evaluate]).to eq([])
      expect(data[:score_distribution].map { |d| d[:count] }).to all(eq(0))
    end

    it "has no participation rate for a presentation nobody can evaluate" do
      create(:presentation, course: course, presentation_date: Date.new(2026, 12, 1), presenters: students)
      expect(data[:presentations].first[:participation_rate]).to be_nil
      expect(data[:totals][:participation_rate]).to be_nil
    end
  end
end
