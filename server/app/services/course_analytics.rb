# Numbers behind the instructor's Course Analytics page.
#
# "Eligible" evaluators of a presentation are the course's students who are
# not presenting it. Participation counts only their evaluations, so a TA's
# evaluation never inflates it.
class CourseAnalytics
  def initialize(course, today: Date.current)
    @course = course
    @today = today
  end

  def to_h
    {
      totals: totals,
      timeline: timeline,
      presentations: presentation_rows,
      score_distribution: score_distribution,
      still_to_evaluate: still_to_evaluate
    }
  end

  private

  attr_reader :course, :today

  def students
    @students ||= User.joins(:course_memberships)
                      .where(course_memberships: { course_id: course.course_id, role_in_course: "student" })
                      .order(:name).to_a
  end

  def presentations
    @presentations ||= course.presentations.includes(:presenters).order(:presentation_date, :start_time).to_a
  end

  def held
    presentations.reject { |p| p.presentation_date > today }
  end

  def evaluations
    @evaluations ||= Evaluation.where(presentation_id: presentations.map(&:presentation_id)).to_a
  end

  def evaluations_by_presentation
    @evaluations_by_presentation ||= evaluations.group_by(&:presentation_id)
  end

  def eligible_for(presentation)
    presenter_ids = presentation.presenters.map(&:user_id)
    students.reject { |s| presenter_ids.include?(s.user_id) }
  end

  def evaluated_by(presentation)
    (evaluations_by_presentation[presentation.presentation_id] || []).map(&:evaluator_id)
  end

  def participation(presentation)
    eligible = eligible_for(presentation)
    done = eligible.count { |s| evaluated_by(presentation).include?(s.user_id) }
    [done, eligible.size]
  end

  def average(values)
    values.empty? ? nil : (values.sum.to_f / values.size).round(2)
  end

  def totals
    done, eligible = held.map { |p| participation(p) }.transpose.map(&:sum)
    {
      students: students.size,
      presentations: presentations.size,
      held: held.size,
      evaluations: evaluations.size,
      participation_rate: eligible.to_i.zero? ? nil : (done.to_f / eligible).round(4),
      average_overall: average(evaluations.map(&:overall_score))
    }
  end

  # Evaluations per day, every day from the first evaluation to today (or to
  # the last evaluation if that is later), with a running total: the usage curve.
  def timeline
    return [] if evaluations.empty?

    per_day = evaluations.group_by { |e| e.submitted_at.in_time_zone.to_date }.transform_values(&:size)
    first = per_day.keys.min
    last = [per_day.keys.max, today].max
    running = 0
    (first..last).map do |day|
      count = per_day.fetch(day, 0)
      running += count
      { date: day.iso8601, count: count, cumulative: running }
    end
  end

  def presentation_rows
    presentations.map do |p|
      done, eligible = participation(p)
      evals = evaluations_by_presentation[p.presentation_id] || []
      {
        id: p.presentation_id,
        title: p.title,
        date: p.presentation_date.iso8601,
        presenters: p.presenters.map(&:name),
        held: p.presentation_date <= today,
        evaluations: evals.size,
        evaluated: done,
        eligible: eligible,
        participation_rate: eligible.zero? ? nil : (done.to_f / eligible).round(4),
        average_overall: average(evals.map(&:overall_score)),
        evaluations_closed: p.evaluations_closed?
      }
    end
  end

  def score_distribution
    counts = evaluations.map(&:overall_score).tally
    (1..5).map { |score| { score: score, count: counts.fetch(score, 0) } }
  end

  # Held presentations that still have students who have not evaluated them.
  def still_to_evaluate
    held.filter_map do |p|
      missing = eligible_for(p).reject { |s| evaluated_by(p).include?(s.user_id) }
      next if missing.empty?

      { id: p.presentation_id, title: p.title, date: p.presentation_date.iso8601,
        evaluations_closed: p.evaluations_closed?,
        students: missing.map { |s| { id: s.user_id, name: s.name } } }
    end
  end
end
