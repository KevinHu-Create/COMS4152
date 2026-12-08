namespace :demo do
  desc "Fill the COMS4152-002 Demo Section with a few weeks of demo activity (safe to run again)"
  task activity: :environment do
    DemoActivity.run
  end
end
