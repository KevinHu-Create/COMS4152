class Presentation < ApplicationRecord
  self.primary_key = 'presentation_id'

  belongs_to :course, foreign_key: 'course_id'

  has_many :presentation_presenters, foreign_key: 'presentation_id', dependent: :destroy
  has_many :presenters, through: :presentation_presenters, source: :user

  has_many :evaluations, foreign_key: 'presentation_id', dependent: :destroy

  TIME_FORMAT = /\A([01]\d|2[0-3]):[0-5]\d\z/

  validates :title, :presentation_date, presence: true
  validates :start_time, :end_time, format: { with: TIME_FORMAT, message: "must look like 14:30" }, allow_blank: true
  validate :end_time_after_start_time
  validate :deadline_not_before_presentation

  def average_score
    evaluations.average(:overall_score)&.round(2)
  end

  def presenter?(user)
    presenters.include?(user)
  end

  def upcoming?
    presentation_date.present? && presentation_date > Date.current
  end

  # Evaluations lock once the (optional) deadline has passed.
  def evaluations_closed?
    evaluation_deadline.present? && Time.current > evaluation_deadline
  end

  def open_for_evaluation?
    !upcoming? && !evaluations_closed?
  end

  # Presentations the user should still evaluate: in one of their courses,
  # already held (today or earlier), still open, not their own, not yet evaluated.
  def self.pending_for(user, course_id: nil)
    scope = where(course_id: user.course_memberships.select(:course_id))
            .where.not(presentation_id: user.evaluations.select(:presentation_id))
            .where.not(presentation_id: user.presentation_presenters.select(:presentation_id))
            .where("presentation_date <= ?", Date.current)
            .where("evaluation_deadline IS NULL OR evaluation_deadline > ?", Time.current)
    scope = scope.where(course_id: course_id) if course_id.present?
    scope.order(:presentation_date, :start_time)
  end

  private

  # Times are stored as "HH:MM" text, so string comparison orders them.
  def end_time_after_start_time
    return if start_time.blank? || end_time.blank?
    return unless start_time.match?(TIME_FORMAT) && end_time.match?(TIME_FORMAT)

    errors.add(:end_time, "must be after the start time") if end_time <= start_time
  end

  def deadline_not_before_presentation
    return if evaluation_deadline.blank? || presentation_date.blank?
    return if evaluation_deadline >= presentation_date.in_time_zone.beginning_of_day

    errors.add(:evaluation_deadline, "must be on or after the presentation date")
  end
end
