# Fills the seeded "COMS4152-002 Demo Section" with a few weeks of made-up
# class activity, so the analytics page has a usage curve to show. It is
# demo data, kept apart from the main course, and safe to run again: people
# and presentations are found or created, and evaluations are only added
# where missing. Each (presentation, student) pair draws from its own fixed
# random seed, so every run makes exactly the same choices.
require "zlib"

class DemoActivity
  PASSWORD = "DemoPass123!".freeze
  STUDENTS = [
    "Avery Chen", "Blake Patel", "Casey Morgan", "Devon Kim", "Emery Lopez", "Finley Brooks",
    "Gray Nakamura", "Harper Singh", "Indigo Rivera", "Jules Okafor", "Kai Novak", "Logan Reyes"
  ].freeze
  # Title, days before today, presenter numbers (1-based into STUDENTS)
  TALKS = [
    ["Kickoff: Team Charters", 27, [1, 2]],
    ["User Stories Workshop", 23, [3, 4]],
    ["BDD with Cucumber", 18, [5, 6]],
    ["Testing with RSpec", 13, [7, 8]],
    ["Deploying to Heroku", 8, [9, 10]],
    ["Iteration Demo Day", 2, [11, 12]],
    ["Final Showcase", -6, [1, 7]]
  ].freeze

  def self.run(today: Date.current, out: $stdout)
    new(today).run(out)
  end

  def initialize(today)
    @today = today
  end

  def run(out)
    course = demo_course
    students = STUDENTS.each_with_index.map { |name, i| demo_student(course, name, i + 1) }
    added = TALKS.sum { |title, days_ago, presenter_numbers| add_talk(course, students, title, days_ago, presenter_numbers) }
    out.puts "Demo activity in #{course.course_code}-#{course.section}: #{students.size} students, " \
             "#{TALKS.size} presentations, #{added} new evaluations."
    course
  end

  private

  attr_reader :today

  def demo_course
    Course.find_by(course_code: "COMS4152", section: "002") ||
      Course.create!(course_code: "COMS4152", section: "002", term: "Fall 2026", title: "COMS4152 Demo Section",
                     instructor: User.find_by(global_role: "instructor") || raise("Run the seeds first: no instructor"))
  end

  def demo_student(course, name, number)
    email = format("demo.student%02d@example.com", number)
    user = User.find_by(email: email) || User.create!(name: name, email: email, password: PASSWORD, global_role: "student")
    CourseMembership.find_or_create_by!(course: course, user: user) { |m| m.role_in_course = "student" }
    user
  end

  def add_talk(course, students, title, days_ago, presenter_numbers)
    date = today - days_ago
    talk = course.presentations.find_or_create_by!(title: title) do |p|
      p.presentation_date = date
      p.start_time = "10:00"
      p.end_time = "10:20"
      p.location = "Mudd 833"
      p.evaluation_deadline = (date + 4).in_time_zone.change(hour: 23, min: 59)
    end
    presenters = presenter_numbers.map { |n| students[n - 1] }
    presenters.each { |s| PresentationPresenter.find_or_create_by!(presentation: talk, user: s) }
    return 0 if date > today

    (students - presenters).count { |student| evaluate(talk, student, date) }
  end

  # About 85% of the class evaluates, most within a day or two of the talk.
  def evaluate(talk, student, date)
    random = Random.new(Zlib.crc32("#{talk.title}|#{student.email}"))
    return false if random.rand > 0.85 || talk.evaluations.exists?(evaluator_id: student.user_id)

    delay_days = [0, 0, 0, 1, 1, 2, 3].sample(random: random)
    submitted = [(date + delay_days).in_time_zone.change(hour: 9 + random.rand(12)), Time.current].min
    clarity, organization, delivery = Array.new(3) { [3, 4, 4, 5, 5].sample(random: random) }
    overall = [[(clarity + organization + delivery) / 3.0 + random.rand(-0.6..0.6), 1].max.round, 5].min
    evaluation = talk.evaluations.new(evaluator: student, clarity_score: clarity, organization_score: organization,
                                      delivery_score: delivery, overall_score: overall, submitted_at: submitted,
                                      comments: COMMENTS.sample(random: random))
    # Back-dated history: the deadline check would refuse evaluations of
    # talks that have since closed, so this one write skips validations.
    evaluation.save!(validate: false)
  end

  COMMENTS = [
    "Clear structure and good pacing.", "The live demo made it click.", "Slides were a bit dense.",
    "Great examples, would like more on edge cases.", "Confident delivery.", nil, nil
  ].freeze
end
