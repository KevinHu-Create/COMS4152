class Course < ApplicationRecord
  self.primary_key = 'course_id'

  belongs_to :instructor, class_name: 'User', foreign_key: 'instructor_id'

  has_many :course_memberships, foreign_key: 'course_id', dependent: :destroy
  has_many :members, through: :course_memberships, source: :user

  has_many :presentations, foreign_key: 'course_id', dependent: :destroy

  validates :course_code, :term, :title, presence: true

  # Invite codes: 8 characters, without look-alikes such as O/0 and I/1.
  JOIN_CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".chars.freeze
  JOIN_CODE_LENGTH = 8

  before_validation :assign_join_code, on: :create
  validates :join_code, presence: true, uniqueness: true,
                        format: { with: /\A[#{JOIN_CODE_ALPHABET.join}]{#{JOIN_CODE_LENGTH}}\z/ }

  def self.generate_join_code
    loop do
      code = Array.new(JOIN_CODE_LENGTH) { JOIN_CODE_ALPHABET.sample }.join
      return code unless exists?(join_code: code)
    end
  end

  # Accepts what people type: any case, spaces or dashes ("abcd-2345").
  def self.find_by_join_code(input)
    code = input.to_s.upcase.gsub(/[^A-Z0-9]/, "")
    code.empty? ? nil : find_by(join_code: code)
  end

  # The old code stops working at once.
  def regenerate_join_code!
    update!(join_code: self.class.generate_join_code)
  end

  STAFF_ROLES = %w[admin instructor ta].freeze

  # The user's role in this course: "admin" (site admin), "instructor",
  # "ta", "student", or nil when the user is not part of the course.
  def role_for(user)
    return nil unless user
    return "admin" if user.global_role == "admin"
    return "instructor" if instructor_id == user.user_id

    course_memberships.find_by(user_id: user.user_id)&.role_in_course
  end

  def member?(user)
    role_for(user).present?
  end

  # Instructors, TAs and admins manage the course's events and members.
  def staff?(user)
    STAFF_ROLES.include?(role_for(user))
  end

  private

  def assign_join_code
    self.join_code ||= self.class.generate_join_code
  end
end
