-- Mirrors the production PostgreSQL schema so Hibernate's `validate` catches any
-- drift between the JPA entities and the real database.
DROP TABLE IF EXISTS post_likes;
DROP TABLE IF EXISTS posts;
DROP TABLE IF EXISTS friendships;
DROP TABLE IF EXISTS hourly_steps;
DROP TABLE IF EXISTS daily_steps;
DROP TABLE IF EXISTS refresh_tokens;
DROP TABLE IF EXISTS user_profiles;
DROP TABLE IF EXISTS users;

CREATE TABLE users (
  id UUID PRIMARY KEY,
  email VARCHAR(255) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  email_verified BOOLEAN NOT NULL DEFAULT TRUE,
  verification_code VARCHAR(6),
  verification_code_expires_at TIMESTAMP,
  pending_email VARCHAR(255),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE user_profiles (
  id UUID PRIMARY KEY REFERENCES users(id),
  -- Plain UNIQUE here, not a case-insensitive index on lower(username) like the real
  -- Postgres schema has - H2 doesn't accept that CREATE INDEX syntax. Case-insensitive
  -- uniqueness is actually enforced at the application level
  -- (UserProfileRepository.existsByUsernameIgnoreCase, checked before every
  -- insert/update), so this weaker DB-level constraint doesn't reduce real test
  -- coverage - see AuthFlowIntegrationTest.registerRejectsDuplicateUsernameCaseInsensitively.
  username VARCHAR(50) NOT NULL UNIQUE,
  full_name VARCHAR(255),
  description VARCHAR(500),
  avatar_id VARCHAR(100),
  age INTEGER,
  weight_kg DECIMAL(5,2),
  height_cm DECIMAL(5,2),
  gender VARCHAR(20),
  profile_completed BOOLEAN DEFAULT FALSE,
  step_goal INTEGER,
  active_minutes_goal INTEGER,
  calorie_goal INTEGER,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE refresh_tokens (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id),
  token_hash VARCHAR(64) UNIQUE NOT NULL,
  expires_at TIMESTAMP NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_refresh_tokens_user ON refresh_tokens(user_id);

CREATE TABLE daily_steps (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id),
  step_date DATE NOT NULL,
  step_count INTEGER NOT NULL DEFAULT 0,
  active_minutes INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_daily_steps_user_date UNIQUE (user_id, step_date)
);

CREATE TABLE hourly_steps (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id),
  step_date DATE NOT NULL,
  hour_of_day INTEGER NOT NULL,
  step_count INTEGER NOT NULL DEFAULT 0,
  active_minutes INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_hourly_steps_user_date_hour UNIQUE (user_id, step_date, hour_of_day)
);

CREATE TABLE friendships (
  id UUID PRIMARY KEY,
  requester_id UUID NOT NULL REFERENCES users(id),
  addressee_id UUID NOT NULL REFERENCES users(id),
  status VARCHAR(20) NOT NULL CHECK (status IN ('PENDING', 'ACCEPTED')),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_friendship_pair UNIQUE (requester_id, addressee_id)
);

CREATE INDEX idx_friendship_requester ON friendships(requester_id);
CREATE INDEX idx_friendship_addressee ON friendships(addressee_id);

CREATE TABLE posts (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id),
  post_date DATE NOT NULL,
  step_count INTEGER NOT NULL,
  step_goal INTEGER NOT NULL,
  active_minutes INTEGER NOT NULL,
  active_minutes_goal INTEGER NOT NULL,
  calorie_count INTEGER NOT NULL,
  calorie_goal INTEGER NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_posts_user ON posts(user_id);

CREATE TABLE post_likes (
  id UUID PRIMARY KEY,
  post_id UUID NOT NULL REFERENCES posts(id),
  user_id UUID NOT NULL REFERENCES users(id),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_post_like UNIQUE (post_id, user_id)
);

CREATE INDEX idx_post_likes_post ON post_likes(post_id);
