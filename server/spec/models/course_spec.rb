require "rails_helper"

RSpec.describe Course, type: :model do
  subject { build(:course) }

  describe "associations" do
    it { is_expected.to belong_to(:instructor).class_name("User") }
    it { is_expected.to have_many(:course_memberships).dependent(:destroy) }
    it { is_expected.to have_many(:members).through(:course_memberships) }
    it { is_expected.to have_many(:presentations).dependent(:destroy) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:course_code) }
    it { is_expected.to validate_presence_of(:term) }
    it { is_expected.to validate_presence_of(:title) }

    it "is valid without a section" do
      expect(build(:course, section: nil)).to be_valid
    end

    it "is invalid without an instructor" do
      expect(build(:course, instructor: nil)).not_to be_valid
    end
  end

  describe "invite codes" do
    it "gets an 8-character code without look-alike characters when created" do
      course = create(:course)
      expect(course.join_code).to match(/\A[A-HJ-NP-Z2-9]{8}\z/)
    end

    it "gives every course a different code" do
      codes = create_list(:course, 5).map(&:join_code)
      expect(codes.uniq.size).to eq(5)
    end

    it "draws again when a generated code is already taken" do
      allow(described_class).to receive(:exists?).and_return(true, false)
      code = described_class.generate_join_code
      expect(described_class).to have_received(:exists?).twice
      expect(code).to match(/\A[A-HJ-NP-Z2-9]{8}\z/)
    end

    it "keeps a code that was given explicitly" do
      expect(create(:course, join_code: "ABCD2345").join_code).to eq("ABCD2345")
    end

    it "rejects a malformed code" do
      course = build(:course, join_code: "abc")
      expect(course).not_to be_valid
      expect(course.errors[:join_code]).to be_present
    end

    it "rejects a code another course already uses" do
      create(:course, join_code: "ABCD2345")
      expect(build(:course, join_code: "ABCD2345")).not_to be_valid
    end

    it "finds a course from a code typed in any case, with spaces or dashes" do
      course = create(:course, join_code: "ABCD2345")
      expect(described_class.find_by_join_code(" abcd-2345 ")).to eq(course)
    end

    it "finds nothing for a blank or unknown code" do
      expect(described_class.find_by_join_code("")).to be_nil
      expect(described_class.find_by_join_code("ZZZZ9999")).to be_nil
    end

    it "replaces the code so the old one stops working" do
      course = create(:course, join_code: "ABCD2345")
      course.regenerate_join_code!
      expect(course.reload.join_code).not_to eq("ABCD2345")
      expect(described_class.find_by_join_code("ABCD2345")).to be_nil
    end
  end

  describe "roles" do
    let(:instructor) { create(:user, :instructor) }
    let(:course) { create(:course, instructor: instructor) }
    let(:student) { create(:user).tap { |u| create(:course_membership, course: course, user: u) } }
    let(:ta) { create(:user, :ta).tap { |u| create(:course_membership, course: course, user: u, role_in_course: "ta") } }
    let(:outsider) { create(:user) }
    let(:admin) { create(:user, :admin) }

    it "knows each user's role" do
      expect(course.role_for(instructor)).to eq("instructor")
      expect(course.role_for(ta)).to eq("ta")
      expect(course.role_for(student)).to eq("student")
      expect(course.role_for(admin)).to eq("admin")
      expect(course.role_for(outsider)).to be_nil
      expect(course.role_for(nil)).to be_nil
    end

    it "treats instructors, TAs and admins as staff" do
      expect([instructor, ta, admin].map { |u| course.staff?(u) }).to all(be true)
      expect(course.staff?(student)).to be false
      expect(course.staff?(outsider)).to be false
    end

    it "treats everyone enrolled as a member" do
      expect([instructor, ta, student, admin].map { |u| course.member?(u) }).to all(be true)
      expect(course.member?(outsider)).to be false
    end

    it "does not give a global instructor any role in someone else's course" do
      expect(course.role_for(create(:user, :instructor))).to be_nil
    end
  end

  describe "members" do
    let(:course) { create(:course) }

    it "returns every enrolled user" do
      students = create_list(:user, 2)
      students.each { |s| create(:course_membership, course: course, user: s) }
      expect(course.members).to match_array(students)
    end

    it "deletes its memberships and presentations when destroyed" do
      create(:course_membership, course: course)
      create(:presentation, course: course)

      expect { course.destroy }
        .to change(CourseMembership, :count).by(-1)
        .and change(Presentation, :count).by(-1)
    end
  end
end
