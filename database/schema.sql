-- Smart Recruitment Platform: core schema (PostgreSQL 16+, pgvector, pg_trgm)
-- Draft for review. Mirrors Foundation Document section 9.
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE TABLE users (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  email VARCHAR(255) NOT NULL UNIQUE,
  password VARCHAR(255) NOT NULL,
  email_verified_at TIMESTAMPTZ,
  platform_role VARCHAR(20) NOT NULL DEFAULT 'candidate'
    CHECK (platform_role IN ('candidate','employer','admin','support')),
  locale VARCHAR(5) NOT NULL DEFAULT 'ar' CHECK (locale IN ('ar','en')),
  timezone VARCHAR(64) NOT NULL DEFAULT 'UTC',
  two_factor_secret TEXT,
  status VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active','disabled')),
  last_login_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ
);

CREATE TABLE consents (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  purpose VARCHAR(40) NOT NULL CHECK (purpose IN ('profile_processing','ai_analysis','discoverability','marketing')),
  policy_version VARCHAR(20) NOT NULL,
  granted BOOLEAN NOT NULL,
  granted_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  revoked_at TIMESTAMPTZ
);

CREATE TABLE candidate_profiles (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  headline VARCHAR(200),
  summary TEXT,
  location_country CHAR(2),
  location_city VARCHAR(120),
  work_types TEXT[] NOT NULL DEFAULT '{}',
  salary_min NUMERIC(12,2),
  salary_max NUMERIC(12,2),
  currency CHAR(3),
  available_from DATE,
  completeness_score SMALLINT NOT NULL DEFAULT 0 CHECK (completeness_score BETWEEN 0 AND 100),
  is_discoverable BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (salary_min IS NULL OR salary_max IS NULL OR salary_min <= salary_max)
);

CREATE TABLE categories (
  id BIGSERIAL PRIMARY KEY,
  name_ar VARCHAR(120) NOT NULL,
  name_en VARCHAR(120) NOT NULL
);

CREATE TABLE skills (
  id BIGSERIAL PRIMARY KEY,
  slug VARCHAR(120) NOT NULL UNIQUE,
  name_ar VARCHAR(120) NOT NULL,
  name_en VARCHAR(120) NOT NULL,
  category_id BIGINT REFERENCES categories(id),
  parent_id BIGINT REFERENCES skills(id),
  is_active BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE skill_aliases (
  id BIGSERIAL PRIMARY KEY,
  skill_id BIGINT NOT NULL REFERENCES skills(id) ON DELETE CASCADE,
  alias VARCHAR(120) NOT NULL,
  normalized_alias VARCHAR(120) NOT NULL,
  locale VARCHAR(5) NOT NULL CHECK (locale IN ('ar','en'))
);
CREATE INDEX skill_aliases_trgm ON skill_aliases USING gin (normalized_alias gin_trgm_ops);

CREATE TABLE candidate_skills (
  id BIGSERIAL PRIMARY KEY,
  candidate_profile_id BIGINT NOT NULL REFERENCES candidate_profiles(id) ON DELETE CASCADE,
  skill_id BIGINT REFERENCES skills(id),
  free_text_name VARCHAR(120),
  proficiency SMALLINT CHECK (proficiency BETWEEN 1 AND 5),
  years_experience NUMERIC(4,1) CHECK (years_experience >= 0),
  source VARCHAR(20) NOT NULL DEFAULT 'manual' CHECK (source IN ('manual','cv_parsed')),
  confirmed BOOLEAN NOT NULL DEFAULT false,
  CHECK (skill_id IS NOT NULL OR free_text_name IS NOT NULL)
);
CREATE UNIQUE INDEX candidate_skills_unique ON candidate_skills (candidate_profile_id, skill_id) WHERE skill_id IS NOT NULL;

CREATE TABLE experiences (
  id BIGSERIAL PRIMARY KEY,
  candidate_profile_id BIGINT NOT NULL REFERENCES candidate_profiles(id) ON DELETE CASCADE,
  title VARCHAR(200) NOT NULL,
  company_name VARCHAR(200),
  employment_type VARCHAR(30),
  start_date DATE NOT NULL,
  end_date DATE,
  is_current BOOLEAN NOT NULL DEFAULT false,
  description TEXT,
  source VARCHAR(20) NOT NULL DEFAULT 'manual' CHECK (source IN ('manual','cv_parsed')),
  user_verified BOOLEAN NOT NULL DEFAULT false,
  CHECK (end_date IS NULL OR end_date >= start_date)
);

CREATE TABLE cv_files (
  id BIGSERIAL PRIMARY KEY,
  candidate_profile_id BIGINT NOT NULL REFERENCES candidate_profiles(id) ON DELETE CASCADE,
  storage_key VARCHAR(255) NOT NULL UNIQUE,
  original_name VARCHAR(255) NOT NULL,
  mime VARCHAR(100) NOT NULL,
  size_bytes INTEGER NOT NULL CHECK (size_bytes > 0 AND size_bytes <= 5242880),
  sha256 CHAR(64) NOT NULL,
  scan_status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (scan_status IN ('pending','clean','infected')),
  is_primary BOOLEAN NOT NULL DEFAULT false,
  uploaded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ
);

CREATE TABLE cv_parses (
  id BIGSERIAL PRIMARY KEY,
  cv_file_id BIGINT NOT NULL REFERENCES cv_files(id) ON DELETE CASCADE,
  status VARCHAR(20) NOT NULL CHECK (status IN ('queued','processing','succeeded','needs_review','failed')),
  provider VARCHAR(40),
  model VARCHAR(80),
  prompt_version VARCHAR(20),
  schema_version VARCHAR(20),
  extracted_json JSONB,
  error_code VARCHAR(60),
  tokens_in INTEGER,
  tokens_out INTEGER,
  estimated_cost_usd NUMERIC(10,6),
  started_at TIMESTAMPTZ,
  finished_at TIMESTAMPTZ
);

CREATE TABLE candidate_embeddings (
  candidate_profile_id BIGINT PRIMARY KEY REFERENCES candidate_profiles(id) ON DELETE CASCADE,
  embedding VECTOR(1536),
  source_hash CHAR(64) NOT NULL,
  model VARCHAR(80) NOT NULL
);
CREATE INDEX candidate_embeddings_hnsw ON candidate_embeddings USING hnsw (embedding vector_cosine_ops);

CREATE TABLE companies (
  id BIGSERIAL PRIMARY KEY,
  owner_user_id BIGINT NOT NULL REFERENCES users(id),
  name VARCHAR(200) NOT NULL,
  slug VARCHAR(200) NOT NULL UNIQUE,
  legal_name VARCHAR(255),
  registration_number VARCHAR(100),
  website VARCHAR(255),
  industry_id BIGINT,
  size_range VARCHAR(20),
  country CHAR(2),
  city VARCHAR(120),
  description_ar TEXT,
  description_en TEXT,
  logo_key VARCHAR(255),
  verification_status VARCHAR(20) NOT NULL DEFAULT 'pending'
    CHECK (verification_status IN ('pending','approved','rejected')),
  verified_at TIMESTAMPTZ,
  status VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active','suspended')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ
);

CREATE TABLE company_members (
  id BIGSERIAL PRIMARY KEY,
  company_id BIGINT NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role VARCHAR(20) NOT NULL CHECK (role IN ('owner','admin','recruiter','interviewer','viewer')),
  invited_by BIGINT REFERENCES users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (company_id, user_id)
);

CREATE TABLE company_invitations (
  id BIGSERIAL PRIMARY KEY,
  company_id BIGINT NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  email VARCHAR(255) NOT NULL,
  role VARCHAR(20) NOT NULL CHECK (role IN ('admin','recruiter','interviewer','viewer')),
  token_hash CHAR(64) NOT NULL UNIQUE,
  expires_at TIMESTAMPTZ NOT NULL,
  accepted_at TIMESTAMPTZ
);

CREATE TABLE jobs (
  id BIGSERIAL PRIMARY KEY,
  company_id BIGINT NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  created_by BIGINT NOT NULL REFERENCES users(id),
  title_ar VARCHAR(200),
  title_en VARCHAR(200),
  slug VARCHAR(220) NOT NULL UNIQUE,
  description TEXT NOT NULL,
  category_id BIGINT REFERENCES categories(id),
  employment_type VARCHAR(30),
  work_type VARCHAR(20) CHECK (work_type IN ('onsite','hybrid','remote')),
  location_country CHAR(2),
  location_city VARCHAR(120),
  salary_min NUMERIC(12,2),
  salary_max NUMERIC(12,2),
  currency CHAR(3),
  show_salary BOOLEAN NOT NULL DEFAULT false,
  experience_min_years NUMERIC(4,1),
  status VARCHAR(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','paused','closed','archived')),
  published_at TIMESTAMPTZ,
  closes_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  CHECK (salary_min IS NULL OR salary_max IS NULL OR salary_min <= salary_max)
);
CREATE INDEX jobs_public_idx ON jobs (status, published_at) WHERE deleted_at IS NULL;
CREATE INDEX jobs_company_idx ON jobs (company_id, status);

CREATE TABLE job_requirements (
  id BIGSERIAL PRIMARY KEY,
  job_id BIGINT NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
  skill_id BIGINT REFERENCES skills(id),
  free_text VARCHAR(200),
  importance VARCHAR(20) NOT NULL CHECK (importance IN ('mandatory','preferred','nice_to_have')),
  weight SMALLINT NOT NULL CHECK (weight BETWEEN 1 AND 3),
  min_years NUMERIC(4,1),
  CHECK (skill_id IS NOT NULL OR free_text IS NOT NULL)
);

CREATE TABLE job_embeddings (
  job_id BIGINT PRIMARY KEY REFERENCES jobs(id) ON DELETE CASCADE,
  embedding VECTOR(1536),
  source_hash CHAR(64) NOT NULL,
  model VARCHAR(80) NOT NULL
);
CREATE INDEX job_embeddings_hnsw ON job_embeddings USING hnsw (embedding vector_cosine_ops);

CREATE TABLE hiring_stages (
  id BIGSERIAL PRIMARY KEY,
  company_id BIGINT NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  name VARCHAR(100) NOT NULL,
  position SMALLINT NOT NULL,
  is_terminal BOOLEAN NOT NULL DEFAULT false
);

CREATE TABLE match_results (
  id BIGSERIAL PRIMARY KEY,
  job_id BIGINT NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
  candidate_profile_id BIGINT NOT NULL REFERENCES candidate_profiles(id) ON DELETE CASCADE,
  algorithm_version VARCHAR(20) NOT NULL,
  total_score SMALLINT NOT NULL CHECK (total_score BETWEEN 0 AND 100),
  components JSONB NOT NULL,
  matched_skills JSONB NOT NULL,
  missing_skills JSONB NOT NULL,
  explanation JSONB NOT NULL,
  confidence VARCHAR(10) NOT NULL CHECK (confidence IN ('low','medium','high')),
  computed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (job_id, candidate_profile_id, algorithm_version)
);
CREATE INDEX match_results_rank_idx ON match_results (job_id, total_score DESC);

CREATE TABLE applications (
  id BIGSERIAL PRIMARY KEY,
  job_id BIGINT NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
  candidate_profile_id BIGINT NOT NULL REFERENCES candidate_profiles(id) ON DELETE CASCADE,
  cv_file_id BIGINT REFERENCES cv_files(id) ON DELETE SET NULL,
  cv_snapshot_key VARCHAR(255) NOT NULL,
  cover_letter TEXT,
  status VARCHAR(20) NOT NULL DEFAULT 'submitted'
    CHECK (status IN ('submitted','under_review','shortlisted','interview','offer','hired','rejected','withdrawn')),
  current_stage_id BIGINT REFERENCES hiring_stages(id),
  match_result_id BIGINT REFERENCES match_results(id),
  submitted_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (job_id, candidate_profile_id)
);
CREATE INDEX applications_job_status_idx ON applications (job_id, status);

CREATE TABLE application_status_history (
  id BIGSERIAL PRIMARY KEY,
  application_id BIGINT NOT NULL REFERENCES applications(id) ON DELETE CASCADE,
  from_status VARCHAR(20),
  to_status VARCHAR(20) NOT NULL,
  changed_by BIGINT REFERENCES users(id),
  reason_code VARCHAR(40),
  note TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE application_notes (
  id BIGSERIAL PRIMARY KEY,
  application_id BIGINT NOT NULL REFERENCES applications(id) ON DELETE CASCADE,
  author_id BIGINT NOT NULL REFERENCES users(id),
  body TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE audit_logs (
  id BIGSERIAL PRIMARY KEY,
  actor_user_id BIGINT REFERENCES users(id) ON DELETE SET NULL,
  actor_type VARCHAR(20) NOT NULL,
  company_id BIGINT REFERENCES companies(id) ON DELETE SET NULL,
  action VARCHAR(80) NOT NULL,
  subject_type VARCHAR(80),
  subject_id BIGINT,
  reason TEXT,
  metadata JSONB,
  ip_hash CHAR(64),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
-- Append-only: revoke UPDATE and DELETE from the application role.
-- REVOKE UPDATE, DELETE ON audit_logs FROM app_role;

CREATE TABLE ai_usage_logs (
  id BIGSERIAL PRIMARY KEY,
  company_id BIGINT REFERENCES companies(id) ON DELETE SET NULL,
  user_id BIGINT REFERENCES users(id) ON DELETE SET NULL,
  feature VARCHAR(60) NOT NULL,
  provider VARCHAR(40) NOT NULL,
  model VARCHAR(80) NOT NULL,
  tokens_in INTEGER NOT NULL DEFAULT 0,
  tokens_out INTEGER NOT NULL DEFAULT 0,
  estimated_cost_usd NUMERIC(10,6) NOT NULL DEFAULT 0,
  status VARCHAR(20) NOT NULL,
  latency_ms INTEGER,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
