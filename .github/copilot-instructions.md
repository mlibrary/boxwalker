# boxwalker

A Rails 8 app (Ruby 3.4) built on [Arclight](https://github.com/projectblacklight/arclight)/Blacklight for
browsing and discovering archival finding aids (EAD/EAD2002 XML) indexed in Solr. It also runs a background
pipeline that converts ingested EAD files into HTML and PDF packages.

## Build, test, and lint

All commands below assume `bundle install` has been run (native deps: `libvips` for image_processing/ruby-vips).
In CI and typically in dev these run directly; in the Docker Hybrid workflow prefix with
`docker compose exec app`, or in all-Docker prefix with `docker compose exec app`.

- Run the full RSpec suite: `bin/rspec`
- Run a single spec file: `bin/rspec spec/services/finding_aid/index_from_ead_spec.rb`
- Run a single example by line number: `bin/rspec spec/services/finding_aid/index_from_ead_spec.rb:42`
- Run the (mostly stub) Minitest suite: `bin/rails db:test:prepare test`
- Run system tests: `bin/rails db:test:prepare test:system`
- Lint (Omakase Rubocop config): `bin/rubocop`, autocorrect with `bin/rubocop -a`
- Security scans used in CI: `bin/brakeman --no-pager`, `bin/bundler-audit`, `bin/importmap audit`

RSpec is the primary test framework (`spec/`); `test/` holds mostly-empty Minitest scaffolding from Rails
generators. Tests require Postgres; CI spins up a `postgres` service (db `boxwalker`, user `myuser`).

## Architecture

### Finding aid ingest pipeline (event-driven, via Resque/ActiveJob)

EAD XML files are ingested asynchronously through a chain of jobs that each enqueue the next on success, driven
by `IngestAutomation::Dispatch.call(event, details)` (`app/services/ingest_automation/dispatch.rb`):

1. `rake arclight:ingest_everything` / `arclight:ingest_file[repo_id,file_name]` (`lib/tasks/ingest.rake`) scan
   `FINDING_AID_DATA/ead/{repo_id}/*.xml` and enqueue `IngestAutomationJob` with event `"ingest.file"`.
2. Dispatch routes `"ingest.file"` → `IngestAutomationIndexJob`, which uses `FindingAid::IndexFromEad` to run the
   file through a Traject indexer (config in `lib/um_arclight/traject/ead2_config.rb`) into Solr, then archives
   the source XML under `FINDING_AID_DATA/xml/{repo_id}/{ead_id}.xml`.
3. On `"index.success"` → `IngestAutomationPackageJob` generates HTML (`FindingAid::PackageArtifact` /
   `Package::Generator`), then on `"html.success"` generates PDF, then emits `"ingest.success"`.
4. Failures (`index.failure`, `html.failure`, `pdf.failure`) are logged by Dispatch, not auto-retried — there is
   no resque-scheduler process running, so job-level `retry_on`/`wait:` delays never fire.
5. Deleting a finding aid (`FindingAid::DeleteFromIndex`) removes the collection doc **and** all of its nested
   component docs by deleting on Solr's `_root_` field (components share `_root_` = the collection's eadid and
   have no own `ead_ssi`/`parent_ssim` back to it).

### Blacklight/Arclight customization

`CatalogController` composes `Blacklight::Catalog` + `BlacklightRangeLimit::ControllerOverride` +
`Arclight::Catalog` + the local `UmArclight::Catalog` concern, then overrides individual Arclight components in
`configure_blacklight` (e.g. `config.index.document_component = UmSearchResultComponent`,
`config.show.sidebar_component = UmSidebarComponent`). Local override components live in `app/components/` and
are prefixed `Um*` (`UmSearchBarComponent`, `UmDocumentComponent`, `UmConstraintsComponent`, etc.) to distinguish
them from the upstream `Arclight::*`/`Blacklight::*` components they replace — when changing search/show page
behavior, find the relevant `Um*` component rather than monkey-patching Arclight directly.

Search submitted via the search bar always adds `group=true` (see `UmSearchBarComponent`), so the default
results page is Arclight's grouped-by-collection view; any custom Solr `rq` re-ranking is ignored on that view.

Blacklight's `filter_search_state_fields` is enabled: any new query-string param must be added to
`config.search_state_fields` (or the `SearchBuilder`) or it will silently be dropped from generated links.

### Archive verification & backlog reingest (`rake boxwalker:*`)

`FindingAid::ArchiveVerifier` (`app/services/finding_aid/archive_verifier.rb`) reads
`FINDING_AID_DATA/verify_eads.json` and determines which eadids are missing their archived
`xml/{repo_id}/{ead_id}.xml`, `pdf/{repo_id}/{ead_id}.pdf`, or `pdf/{repo_id}/{ead_id}.html`. It's the shared
backbone for five rake tasks:

- `rake boxwalker:verify_eads` scans `FINDING_AID_DATA/ead/{repo_id}/*.xml`, normalizes each file's `<eadid>`
  (namespaces are stripped first, since some EAD files declare a default XML namespace that would otherwise
  prevent the `<eadid>` xpath from matching), and writes the full `eadid -> [repo_id/filename, ...]` map to
  `FINDING_AID_DATA/verify_eads.json`. It also flags eadids shared by more than one file, and eadids matching a
  `REDIRECT_MAP` (`config/redirect_map.rb`) source key (i.e. files still using an old, since-redirected id).
- `rake boxwalker:verify_xmls` / `verify_pdfs` / `verify_htmls` report (and `exit 1` on) any eadid backed by
  exactly one source file that's missing its archived XML, PDF, or HTML (the HTML lives alongside the PDF in
  `pdf/{repo_id}/`). Duplicate-key eadids are skipped — they have no single
  unambiguous archive location to check.
- `rake boxwalker:reingest` regenerates `verify_eads.json`, then calls `arclight:ingest_file` for the union of
  eadids missing an archived XML or PDF (each reingested at most once, even if missing both); per-eadid
  failures are caught and reported at the end rather than aborting the whole run.

### Services layout

- `app/services/finding_aid/` — EAD ingest/index/package/delete logic (the core domain operations).
- `app/services/ingest_automation/` — the job-chaining `Dispatch` described above.
- `app/services/package/` — HTML/PDF artifact generation (`Package::Generator`).
- `app/services/solr/` — Solr-specific helpers (e.g. `Solr::BuildSuggest` for the suggest/autocomplete index).
- `app/services/video_embed/` — embed helpers for finding aid digital content.

### Infrastructure (`compose.yml`)

Services: `app` (Rails/Puma), `resque` (background worker: `rake environment resque:work`), `resque-web`
(dashboard on :5678), `solr` (SolrCloud 9.x + `zookeeper`), `postgres` (shared by `app` and `resque`), `redis`
(Resque backend). A one-shot `migrate` service runs `bin/rails db:prepare` before `app`/`resque` start, to avoid
schema-setup races. In Docker Hybrid dev (Rails run on host against containerized Solr/Postgres/Redis), the
`resque`/`app` containers mount only `./data`, not source — rebuild the image (`docker compose build resque`)
after code changes before the worker picks them up.

Solr collection name is `blacklight-collection` in local dev (`solr/dev-init.sh` creates it from
`solr/conf/`); k8s-hosted clusters use their own collection name (e.g. `boxwalker` in production, visible via
the `SOLR_URL` env var) and are deployed separately — this repo has no automated mechanism for pushing
`solr/conf/` to them, it's a manual zip + Solr Config API process.

## Key conventions

- Database is PostgreSQL (`pg` gem), background jobs run on ActiveJob/Resque (`redis`).
- `FINDING_AID_DATA` env var points at the data root containing `ead/{repo_id}/*.xml` (source) and
  `xml/{repo_id}/{ead_id}.xml` (archived copies written during indexing).
- Repository configuration (valid `repo_id`s) comes from `config/repositories.yml`.
- JS/CSS assets use importmap + Propshaft (no Sprockets); CSS is compiled from Sass via `yarn build:css`
  (`cssbundling-rails`). The `resque-web` gem is intentionally *not* used (depends on Sprockets, breaks
  `assets:precompile`); the Resque dashboard runs via `Resque::Server` directly (`config/resque_web.ru`).
