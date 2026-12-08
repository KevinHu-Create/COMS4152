# COMS4152 Presentation Evaluation System

[![CI](https://github.com/KevinHu-Create/COMS4152/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/KevinHu-Create/COMS4152/actions/workflows/ci.yml)

A web application for classroom presentation evaluations for the COMS4152 project. Instructors run courses and schedule presentation events, students evaluate their classmates' presentations, and presenters read anonymous feedback.

## Team Members

| Name | UNI |
|------|-----|
| Dan Lin | dl3762 |
| Kaizhuo Hu | kh3482 |
| Xuhang Yuan | xy2757 |
| Jiajun Chen | jc6949 |

## Links

- **GitHub:** https://github.com/KevinHu-Create/COMS4152
- **Heroku:** https://coms4152-presentation-eval-aa337b06126f.herokuapp.com

  Sign in with any of the demo accounts listed under [Test Accounts](#test-accounts).

## Tech Stack

- **Frontend:** React + TypeScript + Vite
- **Backend:** Ruby on Rails 7.1
- **Database:** SQLite3 locally, PostgreSQL on Heroku

## Features

### Iteration 1
- Sign up and log in
- Create presentation events and choose the presenters
- Submit an evaluation with four scores (Clarity, Organization, Delivery, Overall) and a comment
- Presenters see their averages and anonymous comments
- Instructors see every evaluation with the evaluator's name, plus averages

### Iteration 2
- **Multiple courses:** switch between your courses on the event list; instructors create new courses.
- **Course members:** instructors and TAs add people by email (as student or TA) and remove them. Everyone in the course can see the roster.
- **Edit and delete events:** change the title, date, start/end time, location, description and presenters, or delete the event after a confirmation.
- **Waiting for your evaluation:** students see which held presentations they still need to evaluate. Event cards are tagged *Your presentation*, *Evaluated* or *Upcoming*.
- **Secure passwords:** passwords are stored as bcrypt hashes (at least 6 characters).

### Final iteration
- **Course analytics:** a dashboard for instructors and TAs with the **usage curve** (evaluations submitted over time, running total and per day), participation for every presentation (who could evaluate vs. who did), the distribution of overall scores, and the students who still owe an evaluation. Every chart has hover details and a table view. See [Usage curves](#usage-curves).
- **Invite codes:** each course has an 8-character code. Students join from *Join a course*; staff copy it from the roster page or replace it (the old code stops working).
- **Evaluation deadlines:** an optional deadline per presentation. Until then students can reopen and change their evaluation; afterwards evaluations are locked and the presentation leaves the to-do list.
- **CSV export:** download one presentation's evaluations, or the whole course's, for grading. Text that spreadsheets would run as a formula is neutralised.
- **Redesigned UI and CI:** a sidebar with your courses and shortcuts, and GitHub Actions running both test suites on every push and pull request.

### Rules the app enforces
- Permissions are per course. Only members see a course and its events. Only the course's instructor, its TAs and admins manage events and members and see named results.
- Only enrolled students evaluate, once per presentation, never their own, not before the presentation date, and not after its evaluation deadline. They can change their own evaluation until the deadline.
- Invite codes are shown only to course staff. CSV exports and analytics are for course staff only, because they name evaluators.
- Dates follow New York time (the app's time zone); timestamps are stored in UTC.
- Event end time must be after its start time. Presenters must be members of the course.

Swagger API documentation is available at `/docs`.

## Quick Start

### Prerequisites
- Ruby 3.3.3 (see `server/.ruby-version`; e.g. `rbenv install 3.3.3`)
- Node.js 18+
- SQLite3

### 1. Start Backend Server

```bash
cd server
bundle install
rails server -p 3000
```

The database will be automatically created and seeded on first startup.

### 2. Start Frontend Server

```bash
cd client
npm install
npm run dev
```

### 3. Access the Application

- **Frontend:** http://localhost:5173
- **API Documentation:** http://localhost:3000/docs

## Test Accounts

These fictional accounts are for local demos. All use the password `DemoPass123!`.

| Role | Email | Password |
|------|-------|----------|
| Instructor | instructor@example.com | DemoPass123! |
| TA | ta@example.com | DemoPass123! |
| Student | student1@example.com | DemoPass123! |
| Student | student2@example.com | DemoPass123! |
| Student | student3@example.com | DemoPass123! |
| Student | student4@example.com | DemoPass123! |

The demo data comes from the Rails seeds (`server/db/seeds.rb`), which the backend loads into `server/storage/development.sqlite3` on first startup. `seed.sql` and `database.db` in the repository root are older reference copies and are not used by the app. If your local database was created before passwords were hashed, the server hashes the old passwords on startup, so the demo logins keep working.

## API Endpoints

All endpoints except signup and login need the `Authorization: Bearer <token>` header returned by login.

| Method | Endpoint | Who | Description |
|--------|----------|-----|-------------|
| POST | /api/v1/signup | anyone | Create an account |
| POST | /api/v1/login | anyone | Log in |
| GET | /api/v1/me | signed in | Current user |
| GET | /api/v1/courses | signed in | Your courses, each with `my_role` |
| POST | /api/v1/courses | instructor, admin | Create a course |
| GET | /api/v1/courses/:id | course members | Course details |
| POST | /api/v1/courses/join | signed in | Join a course with its invite code (`code`) |
| POST | /api/v1/courses/:id/join_code | course staff | Replace the invite code |
| GET | /api/v1/courses/:id/analytics | course staff | Totals, usage curve, participation, score distribution, who still owes an evaluation |
| GET | /api/v1/courses/:id/export | course staff | CSV of every evaluation in the course |
| GET | /api/v1/courses/:id/members | course members | Roster |
| POST | /api/v1/courses/:id/members | course staff | Add a member by email (`role`: student or ta) |
| DELETE | /api/v1/courses/:id/members/:user_id | course staff | Remove a member |
| GET | /api/v1/courses/:id/presentations | course members | Events, with `isMine`, `evaluatedByMe`, `upcoming`, `evaluationDeadline`, `evaluationsClosed` |
| POST | /api/v1/courses/:id/presentations | course staff | Create an event |
| GET | /api/v1/presentations/:id | course members | Event details |
| PATCH | /api/v1/presentations/:id | course staff | Update an event (`presenter_ids` replaces presenters) |
| DELETE | /api/v1/presentations/:id | course staff | Delete an event |
| GET | /api/v1/presentations/:id/stats | course staff | Every evaluation with names, and averages |
| GET | /api/v1/presentations/:id/feedback | presenters | Anonymous averages and comments |
| GET | /api/v1/presentations/:id/export | course staff | CSV of the presentation's evaluations |
| GET | /api/v1/presentations/:id/evaluations | course staff | Evaluations with evaluator |
| POST | /api/v1/presentations/:id/evaluations | enrolled students | Submit an evaluation |
| GET, PATCH | /api/v1/presentations/:id/my_evaluation | the evaluator | Read or change your own evaluation (until the deadline) |
| GET | /api/v1/pending_evaluations | signed in | Presentations you still need to evaluate (`course_id` optional) |
| GET | /api/v1/my_presentations | signed in | Feedback on your own presentations |

Course staff means the course's instructor, its TAs, and admins.

## Running the Tests

Requirements: Ruby 3.3.3, Google Chrome (for Cucumber), and the frontend dependencies installed once with `cd client && npm install`.

```bash
cd server
bundle install
bin/test
```

`bin/test` runs RSpec and then Cucumber. Both write to `server/coverage/`, and SimpleCov merges them, so **`server/coverage/index.html` shows the combined RSpec + Cucumber coverage** (shared settings are in `server/.simplecov`). You can also run either suite alone with `bundle exec rspec` or `bundle exec cucumber`.

Current results: **300 RSpec examples and 68 Cucumber scenarios (14 features, 429 steps), all passing; combined line coverage 99.8%, branch coverage 99.3%.**

HTML reports for each suite (written next to the coverage report):

```bash
bundle exec rspec --format progress --format html --out coverage/reports/rspec.html
bundle exec cucumber --format progress --format html --out coverage/reports/cucumber.html
```

### Continuous integration (GitHub Actions)

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs on every push to `main` and on every pull request:

- **RSpec + Cucumber**: installs Ruby 3.3.3 and Node 22, runs both suites (Cucumber in headless Chrome), writes the combined coverage to the run summary, and uploads a **test-reports** artifact with `coverage/index.html`, `coverage/reports/rspec.html` and `coverage/reports/cucumber.html`.
- **Frontend**: ESLint, TypeScript type-check and the production build.

See the results in the repository's **Actions** tab; open a run and download **test-reports** to view the HTML reports.

### User stories (Cucumber)

The user stories in `server/features/` run end to end: Cucumber builds the React client, serves it together with the Rails API, and drives it in headless Chrome (Capybara and Cuprite).

- `HEADLESS=false bundle exec cucumber` opens a visible Chrome window so you can watch the scenarios.
- `SKIP_CLIENT_BUILD=1 bundle exec cucumber` reuses the last frontend build, which is faster when only Ruby code changed.

| Feature | Scenarios |
|---------|-----------|
| `user_login.feature` | Log in; wrong password; event list requires login |
| `user_signup.feature` | Create an account; email already registered; password too short; password stored encrypted |
| `view_presentation.feature` | See an event with its date and presenter; empty list; students cannot manage events |
| `create_presentation.feature` | Create an event with a presenter; with time and location; with an evaluation deadline; end before start rejected; title required |
| `edit_presentation.feature` | Change title and location; change presenters; times out of order; deadline before the date; delete; cancel delete; students cannot edit |
| `manage_courses.feature` | Create a course; title required; switch courses; remembers the chosen course; students cannot create courses; new accounts start without courses |
| `manage_members.feature` | Add a student; add a TA; unknown email; already a member; remove; cancel removal; students see the roster read-only; outsiders cannot see or evaluate events |
| `submit_evaluation.feature` | Submit scores and comment; own presentation; not held yet; every category required; change my evaluation before the deadline; locked after the deadline (new and existing) |
| `pending_evaluations.feature` | Waiting list; evaluated presentations leave it; own presentations excluded; per course; closed presentations excluded; none for instructors |
| `join_course.feature` | Join with an invite code; any case and no dash; wrong code; already in the course; instructor replaces the code; students never see it |
| `export_results.feature` | Download one presentation's CSV; download the whole course's CSV (both read back and checked); students cannot export |
| `course_analytics.feature` | Participation, score figures and who is behind; usage curve as a table; empty course; open from the sidebar; students refused |
| `view_feedback.feature` | Presenter sees averages and anonymous comments; no feedback yet |
| `view_result.feature` | Instructor sees totals, averages and each evaluation; no evaluations yet; students are refused |

### Unit and API tests (RSpec)

- The test database (`server/storage/test.sqlite3`) is rebuilt from `schema.sql` on every run, so no setup is needed. It never touches the development database.
- The run fails if line coverage drops below 80%.
- Run one file with `bundle exec rspec spec/requests/evaluations_spec.rb`.

| Spec | What it covers |
|------|----------------|
| `spec/models/user_spec.rb` | Validations, bcrypt password hashing and minimum length, upgrading old plain-text passwords |
| `spec/models/course_spec.rb` | Validations, per-course roles (`role_for`, `member?`, `staff?`), invite codes (format, uniqueness, collisions, lookup, replacement), dependent deletes |
| `spec/models/presentation_spec.rb` | Validations, HH:MM times and end after start, evaluation deadline rules, `upcoming?`, `pending_for`, `presenter?`, `average_score` |
| `spec/models/evaluation_spec.rb` | Score range 1 to 5, one evaluation per person, no self-evaluation, not before the presentation date, locked after the deadline |
| `spec/models/course_membership_spec.rb`, `presentation_presenter_spec.rb` | Roles in a course, unique enrollment, associations |
| `spec/requests/auth_spec.rb` | Signup (password rules, never storing or returning the password), login, `/me`, missing or forged tokens |
| `spec/requests/courses_spec.rb` | Course list with `my_role`, creating courses, members-only access, adding and removing members, invite codes (join, replace, hidden from students), course CSV export, analytics access |
| `spec/requests/presentations_spec.rb` | Event CRUD for course staff, presenter changes in one transaction, deadlines, per-user flags, anonymous feedback, stats, presentation CSV export |
| `spec/requests/evaluations_spec.rb` | Submitting evaluations (enrollment, self, duplicate, future, closed and out-of-range cases), reading and changing your own evaluation, staff-only listing, pending evaluations |
| `spec/requests/frontend_spec.rb` | Serving the React app for client-side routes |
| `spec/services/course_analytics_spec.rb` | Participation (presenters and TAs excluded), usage curve with running totals, score distribution, students still to evaluate, empty courses |
| `spec/services/results_csv_spec.rb` | CSV columns and rows, commas and line breaks, group presenters, formula neutralising, file names |
| `spec/services/demo_activity_spec.rb` | Demo data stays in the demo section, spreads over weeks, never self-evaluates, is safe to run twice |
| `spec/db/schema_consistency_spec.rb` | `schema.sql` (tests, local) and `db/schema.rb` (Heroku) define the same tables and columns, and the version matches the newest migration |
| `spec/lib/static_cache_headers_spec.rb` | Long caching for fingerprinted assets only |

## Usage curves

The analytics page (*Course analytics* in the sidebar, or **Analytics** on the event list) plots how the class uses the product. The screenshots below show the **COMS4152-002 Demo Section**, filled with demo activity by `rails demo:activity`: 12 demo students, six presentations over four weeks plus one upcoming, and their evaluations spread over the days after each talk. **This is generated demo data, not real usage**; the main course, COMS4152-001, keeps only the seed data and whatever people enter.

![Usage curve: evaluations submitted over time](docs/screenshots/usage-curve.png)

![Course analytics dashboard](docs/screenshots/analytics-dashboard.png)

To recreate the demo activity (safe to run again; it only adds what is missing):

```bash
cd server && bin/rails demo:activity              # local
heroku run rails demo:activity -a coms4152-presentation-eval   # Heroku
```

## Project Structure

```
COMS4152/
├── client/                 # React frontend
│   ├── src/
│   │   ├── components/     # React pages (event list, courses, evaluation, results)
│   │   ├── api.ts          # API client functions
│   │   └── App.tsx         # Main app with routing
│   └── package.json
├── server/                 # Rails backend
│   ├── app/
│   │   ├── controllers/    # API controllers
│   │   └── models/         # ActiveRecord models
│   ├── config/
│   │   └── routes.rb       # API routes
│   ├── db/
│   │   └── seeds.rb        # Seed data
│   ├── app/services/       # Analytics, CSV export, demo activity
│   ├── bin/test            # Runs RSpec + Cucumber with combined coverage
│   ├── features/           # Cucumber user stories and step definitions
│   ├── spec/               # RSpec tests (models/, requests/, factories/)
│   └── swagger/            # API documentation
├── .github/workflows/ci.yml # GitHub Actions: tests, coverage and frontend build
├── docs/screenshots/       # Usage curve and dashboard screenshots
├── schema.sql              # Database schema
└── README.md
```

## Deployment (Heroku)

The app is deployed as a single Heroku app on the **container stack**. The root `Dockerfile` builds the React client with `VITE_API_BASE_URL=/api/v1` and copies it into the Rails app's `public/`, so Rails serves both the API and the frontend from the same origin. `heroku.yml` runs `rails db:prepare` in the release phase, which creates the PostgreSQL tables from `server/db/schema.rb` and loads the demo seeds on the first deploy.

First-time setup (already done for the app above):

```bash
heroku create <app-name> --stack container
heroku addons:create heroku-postgresql:essential-0
heroku config:set SECRET_KEY_BASE=$(openssl rand -hex 64)
git push heroku main
```

To redeploy after changes are merged into `main`:

```bash
git push heroku main
```

`server/db/schema.rb` (used on Heroku) mirrors `schema.sql` (used locally); `spec/db/schema_consistency_spec.rb` fails if they drift apart. Schema changes go in `server/db/migrate/` as migrations that skip work the database already has, so they are safe on Heroku and on local databases. The local server applies pending migrations at startup, so teammates' older databases upgrade themselves. Data changes for the existing Heroku database go in `server/db/migrate/` (for example, hashing the old plain-text passwords); `rails db:prepare` runs them on the next deploy.

## Database Reset

To reset the database with fresh seed data:

```bash
cd server
rm -f storage/development.sqlite3*
rails server -p 3000
```

The server will automatically recreate and seed the database.
