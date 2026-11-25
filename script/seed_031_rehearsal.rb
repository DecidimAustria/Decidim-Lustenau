# frozen_string_literal: true

# Standalone fixture loader for an EMPTY disposable local database.
require "active_record"
require "open3"
require "bcrypt"
empty_fixture = ENV["REHEARSAL_EMPTY"] == "1"
ActiveRecord::Base.establish_connection(adapter: "postgresql", host: "/private/tmp/lustenau031-pg/socket", port: 55440, username: "decidim_upgrade", database: empty_fixture ? "lustenau_031_empty_rehearsal" : "lustenau_031_data_rehearsal")
connection = ActiveRecord::Base.connection
abort "Rehearsal database must be empty; no existing data will be replaced" unless connection.tables.empty?
baseline_ref = "86ef9e524b708cae7a2f1c9cd7fe3c599a08ef21"
schema, status = Open3.capture2("git", "show", "#{baseline_ref}:db/schema.rb")
abort "Could not read the pre-upgrade schema" unless status.success?
ActiveRecord::Schema.verbose = false
seen = {}
source = schema.lines.reject do |line|
  next false unless line.strip.start_with?("add_foreign_key ")
  duplicate = seen[line]
  seen[line] = true
  duplicate
end.join
eval(source, TOPLEVEL_BINDING, "#{baseline_ref}:db/schema.rb")
c = ActiveRecord::Base.connection
c.create_table(:schema_migrations, id: false) { |t| t.string :version, null: false } unless c.table_exists?(:schema_migrations)
Open3.capture2("git", "ls-tree", "-r", "--name-only", baseline_ref, "db/migrate").first.lines.each do |file|
  version = File.basename(file.strip).split("_").first
  c.execute("INSERT INTO schema_migrations (version) VALUES (#{c.quote(version)}) ON CONFLICT DO NOTHING")
end
exit if empty_fixture
models = %w(organizations participatory_process_groups participatory_processes components content_blocks users).to_h do |name|
  [name, Class.new(ActiveRecord::Base) { self.table_name = "decidim_#{name}"; self.inheritance_column = :_type_disabled }]
end
org = models.fetch("organizations").create!(name: { de: "Upgradeprobe" }, host: "upgrade.example.org", default_locale: "de", available_locales: %w(de en), reference_prefix: "UPG", tos_version: Time.now, cta_button_text: { de: "Mitmachen", en: "Participate" }, cta_button_path: "/processes", highlighted_content_banner_title: { de: "Banner" }, header_snippets: '<script>window.upgradeProbe = true;</script>')
models.fetch("content_blocks").create!(manifest_name: "hero", scope_name: "homepage", decidim_organization_id: org.id, settings: { existing_setting: "preserve-me" }, published_at: Time.now)
models.fetch("content_blocks").create!(manifest_name: "highlighted_content_banner", scope_name: "homepage", decidim_organization_id: org.id, settings: {})
group = models.fetch("participatory_process_groups").create!(id: 2, title: { de: "Upgradegruppe" }, description: { de: "Gruppe" }, decidim_organization_id: org.id)
process = models.fetch("participatory_processes").create!(slug: "upgradeprobe", title: { de: "Upgradeprobe" }, subtitle: { de: "Untertitel" }, short_description: { de: "Kurztext" }, description: { de: "<p>Hello</p>" }, decidim_organization_id: org.id, decidim_participatory_process_group_id: group.id, published_at: Time.now)
models.fetch("components").create!(manifest_name: "proposals", name: { de: "Ideen" }, participatory_space_id: process.id, participatory_space_type: "Decidim::ParticipatoryProcess", published_at: Time.now)
models.fetch("content_blocks").create!(id: 18, manifest_name: "html_1", scope_name: "participatory_process_group_homepage", scoped_resource_id: group.id, decidim_organization_id: org.id, settings: { html_content: { de: "<p>Erhaltener Inhalt</p>" } }, published_at: Time.now, weight: 2)
models.fetch("users").create!(type: "Decidim::User", name: "Upgrade User", nickname: "upgradeuser", email: "upgrade-user@example.org", encrypted_password: BCrypt::Password.create("LocalRehearsalPassword123!"), decidim_organization_id: org.id, confirmed_at: Time.now, accepted_tos_version: Time.now, locale: "de")

def table(name)
  Class.new(ActiveRecord::Base) { self.table_name = name; self.inheritance_column = :_type_disabled }
end
user = models.fetch("users").first
component_attributes = { name: { de: "Probe" }, participatory_space_id: process.id, participatory_space_type: "Decidim::ParticipatoryProcess", published_at: Time.now }
survey_component = models.fetch("components").create!(**component_attributes, manifest_name: "surveys")
survey = table("decidim_surveys_surveys").create!(decidim_component_id: survey_component.id, published_at: Time.now, allow_answers: true, allow_editing_answers: true)
questionnaire = table("decidim_forms_questionnaires").create!(title: { de: "Fragebogen" }, description: { de: "<p>Probe</p>" }, tos: { de: "Zustimmung" }, questionnaire_for_type: "Decidim::Surveys::Survey", questionnaire_for_id: survey.id, published_at: Time.now)
question = table("decidim_forms_questions").create!(decidim_questionnaire_id: questionnaire.id, position: 0, question_type: "single_option", body: { de: "Frage" })
option = table("decidim_forms_answer_options").create!(decidim_question_id: question.id, body: { de: "Option" }, free_text: false)
84.times do |i|
  answer = table("decidim_forms_answers").create!(body: "Antwort #{i}", decidim_user_id: user.id, decidim_questionnaire_id: questionnaire.id, decidim_question_id: question.id, session_token: "synthetic-#{i}", ip_hash: "synthetic-hash-#{i}")
  table("decidim_forms_answer_choices").create!(decidim_answer_id: answer.id, decidim_answer_option_id: option.id, position: 0, body: { de: "Option" })
end
meeting_component = models.fetch("components").create!(**component_attributes, manifest_name: "meetings")
meeting = table("decidim_meetings_meetings").create!(title: { de: "Treffen" }, description: { de: "<p>Treffen</p>" }, decidim_component_id: meeting_component.id, decidim_author_type: "Decidim::User", decidim_author_id: user.id, start_time: Time.now + 86_400, end_time: Time.now + 90_000, published_at: Time.now, registrations_enabled: true)
table("decidim_meetings_registrations").create!(decidim_user_id: user.id, decidim_meeting_id: meeting.id, code: "REHEARSAL", public_participation: true)
# These historical polymorphic references are repaired by data:migrate.
table("versions").create!(item_type: "Decidim::Forms::Answer", item_id: 1, event: "update", object_changes: { body: ["before", "after"] })
table("decidim_attachments").create!(title: { de: "Synthetischer Anhang" }, attached_to_type: "Decidim::Forms::Answer", attached_to_id: 1, content_type: "text/plain", file_size: "0")
# 0.31.9 must tolerate an organization whose highlighted banner was deleted.
without_banner = models.fetch("organizations").create!(name: { de: "Ohne Banner", en: "No banner" }, host: "without-banner.example.org", default_locale: "de", available_locales: %w(de en), reference_prefix: "NOBANNER", tos_version: Time.now)
models.fetch("content_blocks").create!(manifest_name: "hero", scope_name: "homepage", decidim_organization_id: without_banner.id, settings: { existing_setting: "second-hero" })
puts "Seeded 0.30.9 schema with 84 answers/choices, one registration, HTML block and historical answer references"
