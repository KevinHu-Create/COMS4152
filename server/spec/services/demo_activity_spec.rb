require "rails_helper"

RSpec.describe DemoActivity do
  let(:today) { Date.new(2026, 12, 7) }
  let!(:instructor) { create(:user, :instructor) }
  let!(:demo_course) { create(:course, course_code: "COMS4152", section: "002", instructor: instructor) }
  let(:out) { StringIO.new }

  before { travel_to Time.zone.local(2026, 12, 7, 20) }
  after { travel_back }

  def run = described_class.run(today: today, out: out)

  it "adds students, presentations and evaluations to the demo section only" do
    other = create(:course, section: "001")
    run

    expect(demo_course.course_memberships.where(role_in_course: "student").count).to eq(12)
    expect(demo_course.presentations.count).to eq(7)
    expect(Evaluation.joins(:presentation).where(presentations: { course_id: demo_course.course_id }).count).to be > 40
    expect(other.presentations).to be_empty
  end

  it "spreads evaluations over the weeks before today" do
    run
    days = Evaluation.pluck(:submitted_at).map(&:to_date).uniq
    expect(days.size).to be >= 8
    expect(days.max).to be <= today
  end

  it "never lets presenters evaluate their own talk and leaves the upcoming talk alone" do
    run
    Presentation.includes(:presenters, :evaluations).find_each do |talk|
      expect(talk.evaluations.map(&:evaluator_id) & talk.presenters.map(&:user_id)).to be_empty
    end
    expect(Presentation.find_by!(title: "Final Showcase").evaluations).to be_empty
  end

  it "keeps scores between 1 and 5" do
    run
    expect(Evaluation.pluck(:overall_score)).to all(be_between(1, 5))
  end

  it "is safe to run again" do
    run
    expect { run }.not_to(change { [User.count, Presentation.count, Evaluation.count] })
  end

  it "reports what it did" do
    run
    expect(out.string).to match(/COMS4152-002: 12 students, 7 presentations, \d+ new evaluations/)
  end

  it "creates the demo section when the seeds did not" do
    demo_course.destroy!
    expect { run }.to change(Course, :count).by(1)
  end

  it "needs an instructor from the seeds" do
    demo_course.destroy!
    instructor.destroy!
    expect { run }.to raise_error(RuntimeError, /Run the seeds first/)
  end

  it "runs from rake demo:activity" do
    require "rake"
    Rails.application.load_tasks unless Rake::Task.task_defined?("demo:activity")
    task = Rake::Task["demo:activity"]
    task.reenable
    expect { task.invoke }.to output(/Demo activity in COMS4152-002/).to_stdout
    expect(demo_course.presentations.count).to eq(7)
  end
end
