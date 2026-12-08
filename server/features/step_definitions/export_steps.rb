require "csv"

DOWNLOAD_DIR = Rails.root.join("tmp", "cucumber_downloads")

Before("@download") do
  FileUtils.rm_rf(DOWNLOAD_DIR)
  FileUtils.mkdir_p(DOWNLOAD_DIR)
  page.driver.browser.downloads.set_behavior(save_path: DOWNLOAD_DIR.to_s)
end

Given("{string} evaluated {string}") do |name, title|
  create(:evaluation, presentation: Presentation.find_by!(title: title), evaluator: student_named(name))
end

Then("the file {string} should be downloaded with {int} evaluations") do |filename, count|
  path = DOWNLOAD_DIR.join(filename)
  Timeout.timeout(10) { sleep 0.1 until path.exist? && !path.read.empty? }
  @download = CSV.parse(path.read, headers: true)
  expect(@download.headers).to eq(ResultsCsv::HEADERS)
  expect(@download.size).to eq(count)
end

Then("the downloaded file should include {string} with an overall score of {int}") do |name, score|
  row = @download.find { |r| r["Evaluator"] == name }
  expect(row).not_to be_nil
  expect(row["Overall"]).to eq(score.to_s)
end

Then("the downloaded file should cover {string} and {string}") do |first, second|
  expect(@download.map { |r| r["Presentation"] }.uniq).to contain_exactly(first, second)
end
