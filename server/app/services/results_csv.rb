require "csv"

# Builds the CSV files instructors download from the results pages: one row
# per evaluation, with the course, presentation and evaluator spelled out.
class ResultsCsv
  HEADERS = [
    "Course", "Presentation", "Date", "Presenters", "Evaluator", "Evaluator email",
    "Clarity", "Organization", "Delivery", "Overall", "Comments", "Submitted at"
  ].freeze

  # Spreadsheet apps run cells that start with these as formulas, so text
  # from users (comments, names, titles) is prefixed with a quote.
  FORMULA_START = /\A[=+\-@\t\r]/

  def self.for_presentation(presentation)
    build(presentation.evaluations.includes(:evaluator, presentation: [:course, :presenters]))
  end

  def self.for_course(course)
    evaluations = Evaluation.joins(:presentation)
                            .where(presentations: { course_id: course.course_id })
                            .includes(:evaluator, presentation: [:course, :presenters])
                            .order("presentations.presentation_date", "presentations.presentation_id", :submitted_at)
    build(evaluations)
  end

  def self.filename(*parts)
    stem = parts.compact.join(" ").parameterize
    "#{stem.presence || 'results'}-evaluations.csv"
  end

  def self.safe(value)
    value.is_a?(String) && value.match?(FORMULA_START) ? "'#{value}" : value
  end

  def self.build(evaluations)
    CSV.generate do |csv|
      csv << HEADERS
      evaluations.each do |e|
        p = e.presentation
        course = p.course
        csv << [
          [course.course_code, course.section].compact.join("-"),
          p.title,
          p.presentation_date.iso8601,
          p.presenters.map(&:name).join("; "),
          e.evaluator.name,
          e.evaluator.email,
          e.clarity_score, e.organization_score, e.delivery_score, e.overall_score,
          e.comments,
          e.submitted_at.utc.iso8601
        ].map { |value| safe(value) }
      end
    end
  end
  private_class_method :build
end
