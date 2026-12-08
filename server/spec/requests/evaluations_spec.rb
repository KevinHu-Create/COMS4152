require "rails_helper"

RSpec.describe "Evaluations API", type: :request do
  let(:instructor) { create(:user, :instructor) }
  let(:presenter) { create(:user) }
  let(:student) { create(:user, name: "Alice") }
  let(:course) { create(:course, instructor: instructor) }
  let(:presentation) { create(:presentation, course: course, presenters: [presenter]) }
  let(:scores) { { clarity_score: 5, organization_score: 4, delivery_score: 4, overall_score: 5, comments: "Nice work" } }

  before do
    create(:course_membership, course: course, user: student)
    create(:course_membership, course: course, user: presenter)
  end

  describe "POST /api/v1/presentations/:id/evaluations" do
    it "records a student's evaluation" do
      expect {
        post "/api/v1/presentations/#{presentation.presentation_id}/evaluations",
             params: scores, headers: auth_headers(student)
      }.to change(Evaluation, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(json).to include("clarity" => 5, "organization" => 4, "delivery" => 4, "overall" => 5,
                              "comments" => "Nice work")
      expect(Evaluation.last.evaluator).to eq(student)
    end

    it "does not reveal the evaluator in the response" do
      post "/api/v1/presentations/#{presentation.presentation_id}/evaluations",
           params: scores, headers: auth_headers(student)
      expect(json).not_to have_key("evaluator")
    end

    it "ignores an evaluator_id sent by the client" do
      post "/api/v1/presentations/#{presentation.presentation_id}/evaluations",
           params: scores.merge(evaluator_id: instructor.user_id), headers: auth_headers(student)
      expect(Evaluation.last.evaluator).to eq(student)
    end

    it "stops a presenter from evaluating their own presentation" do
      post "/api/v1/presentations/#{presentation.presentation_id}/evaluations",
           params: scores, headers: auth_headers(presenter)
      expect(response).to have_http_status(:unprocessable_content)
      expect(json["errors"]).to include("You cannot evaluate your own presentation")
    end

    it "stops a second evaluation from the same person" do
      create(:evaluation, presentation: presentation, evaluator: student)
      post "/api/v1/presentations/#{presentation.presentation_id}/evaluations",
           params: scores, headers: auth_headers(student)
      expect(response).to have_http_status(:unprocessable_content)
      expect(json["errors"]).to include("Evaluator has already submitted an evaluation")
    end

    it "rejects scores outside 1 to 5" do
      post "/api/v1/presentations/#{presentation.presentation_id}/evaluations",
           params: scores.merge(clarity_score: 9), headers: auth_headers(student)
      expect(response).to have_http_status(:unprocessable_content)
    end

    it "rejects an evaluation with a missing score" do
      post "/api/v1/presentations/#{presentation.presentation_id}/evaluations",
           params: scores.except(:delivery_score), headers: auth_headers(student)
      expect(response).to have_http_status(:unprocessable_content)
      expect(json["errors"]).to include("Delivery score can't be blank")
    end

    it "refuses an evaluation before the presentation has happened" do
      future = create(:presentation, course: course, presentation_date: Date.current + 2)
      post "/api/v1/presentations/#{future.presentation_id}/evaluations", params: scores, headers: auth_headers(student)
      expect(response).to have_http_status(:unprocessable_content)
      expect(json["errors"]).to include("This presentation has not happened yet")
    end

    it "refuses students who are not enrolled in the course" do
      outsider = create(:user)
      post "/api/v1/presentations/#{presentation.presentation_id}/evaluations",
           params: scores, headers: auth_headers(outsider)
      expect(response).to have_http_status(:forbidden)
      expect(json["error"]).to eq("You are not enrolled in this course")
      expect(Evaluation.count).to eq(0)
    end

    it "requires login" do
      post "/api/v1/presentations/#{presentation.presentation_id}/evaluations", params: scores
      expect(response).to have_http_status(:unauthorized)
    end

    it "returns 404 for a missing presentation" do
      post "/api/v1/presentations/999999/evaluations", params: scores, headers: auth_headers(student)
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /api/v1/presentations/:id/evaluations" do
    before { create(:evaluation, presentation: presentation, evaluator: student) }

    it "lets an instructor see evaluations with evaluator names" do
      get "/api/v1/presentations/#{presentation.presentation_id}/evaluations", headers: auth_headers(instructor)

      expect(response).to have_http_status(:ok)
      expect(json.size).to eq(1)
      expect(json.first["evaluator"]).to eq("id" => student.user_id, "name" => "Alice")
    end

    it "lets a TA of the course see evaluations" do
      ta = create(:user, :ta)
      create(:course_membership, course: course, user: ta, role_in_course: "ta")
      get "/api/v1/presentations/#{presentation.presentation_id}/evaluations", headers: auth_headers(ta)
      expect(response).to have_http_status(:ok)
    end

    it "forbids an instructor of a different course" do
      get "/api/v1/presentations/#{presentation.presentation_id}/evaluations",
          headers: auth_headers(create(:user, :instructor))
      expect(response).to have_http_status(:forbidden)
    end

    it "forbids students from listing evaluations" do
      get "/api/v1/presentations/#{presentation.presentation_id}/evaluations", headers: auth_headers(student)
      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "GET /api/v1/pending_evaluations" do
    it "includes the course code and start time" do
      create(:presentation, course: course, title: "Demo", start_time: "10:00", end_time: nil)
      get "/api/v1/pending_evaluations", headers: auth_headers(student)
      expect(json.first).to include("title" => "Demo", "course" => "COMS4152", "startTime" => "10:00")
    end

    it "can be limited to one course" do
      other = create(:course, course_code: "COMS4111")
      create(:course_membership, course: other, user: student)
      create(:presentation, course: other, title: "Elsewhere")
      create(:presentation, course: course, title: "Here")

      get "/api/v1/pending_evaluations", params: { course_id: course.course_id }, headers: auth_headers(student)
      expect(json.map { |p| p["title"] }).to eq(["Here"])
    end

    it "lists past and current presentations in the student's courses that still need an evaluation" do
      today = create(:presentation, course: course, title: "Today", presentation_date: Date.current, presenters: [presenter])
      past = create(:presentation, course: course, title: "Last week", presentation_date: Date.current - 7)

      get "/api/v1/pending_evaluations", headers: auth_headers(student)

      expect(response).to have_http_status(:ok)
      expect(json.map { |p| p["id"] }).to contain_exactly(today.presentation_id, past.presentation_id)
      expect(json.find { |p| p["id"] == today.presentation_id }["presenters"]).to eq([presenter.name])
    end

    it "leaves out presentations that are already evaluated, in the future, the user's own, or in other courses" do
      evaluated = create(:presentation, course: course)
      create(:evaluation, presentation: evaluated, evaluator: student)
      create(:presentation, course: course, presentation_date: Date.current + 3)
      create(:presentation, course: course, presenters: [student])
      create(:presentation) # another course

      get "/api/v1/pending_evaluations", headers: auth_headers(student)

      expect(json).to eq([])
    end
  end

  describe "my evaluation" do
    let(:path) { "/api/v1/presentations/#{presentation.presentation_id}/my_evaluation" }
    let!(:mine) do
      create(:evaluation, presentation: presentation, evaluator: student,
                          clarity_score: 4, organization_score: 4, delivery_score: 3, overall_score: 4, comments: "Good")
    end

    describe "GET" do
      it "returns the student's own evaluation" do
        get path, headers: auth_headers(student)
        expect(response).to have_http_status(:ok)
        expect(json).to include("id" => mine.evaluation_id, "overall" => 4, "comments" => "Good")
      end

      it "is 404 for someone who has not evaluated" do
        other = create(:user)
        create(:course_membership, course: course, user: other)
        get path, headers: auth_headers(other)
        expect(response).to have_http_status(:not_found)
        expect(json["error"]).to eq("You have not evaluated this presentation")
      end
    end

    describe "PATCH" do
      it "updates the scores and comment" do
        patch path, params: { overall_score: 5, comments: "Even better on reflection" }, headers: auth_headers(student), as: :json

        expect(response).to have_http_status(:ok)
        expect(mine.reload).to have_attributes(overall_score: 5, comments: "Even better on reflection", clarity_score: 4)
        expect(Evaluation.where(presentation: presentation, evaluator: student).count).to eq(1)
      end

      it "rejects an out-of-range score" do
        patch path, params: { overall_score: 9 }, headers: auth_headers(student), as: :json
        expect(response).to have_http_status(:unprocessable_content)
        expect(mine.reload.overall_score).to eq(4)
      end

      it "is refused once evaluations have closed" do
        presentation.update_columns(presentation_date: Date.current - 3, evaluation_deadline: 1.minute.ago)
        patch path, params: { overall_score: 1 }, headers: auth_headers(student), as: :json

        expect(response).to have_http_status(:unprocessable_content)
        expect(json["errors"]).to include("Evaluations for this presentation are closed")
        expect(mine.reload.overall_score).to eq(4)
      end

      it "only ever changes the caller's own evaluation" do
        other = create(:user)
        create(:course_membership, course: course, user: other)
        patch path, params: { overall_score: 1 }, headers: auth_headers(other), as: :json
        expect(response).to have_http_status(:not_found)
        expect(mine.reload.overall_score).to eq(4)
      end
    end

    it "does not accept a new evaluation after the deadline" do
      closed = create(:presentation, course: course, presentation_date: Date.current - 3, evaluation_deadline: 1.minute.ago)
      post "/api/v1/presentations/#{closed.presentation_id}/evaluations", params: scores, headers: auth_headers(student)
      expect(response).to have_http_status(:unprocessable_content)
      expect(json["errors"]).to include("Evaluations for this presentation are closed")
    end
  end
end
