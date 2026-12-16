CREATE DATABASE IF NOT EXISTS mindmender
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE mindmender;

CREATE TABLE IF NOT EXISTS users (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(120) NOT NULL,
  email VARCHAR(190) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email (email)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS categories (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(80) NOT NULL,
  slug VARCHAR(90) NOT NULL,
  kind ENUM('breathing', 'affirmation', 'sound') NOT NULL,
  description VARCHAR(255) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_categories_slug (slug),
  KEY idx_categories_kind (kind)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS breathing_exercises (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  category_id BIGINT UNSIGNED NULL,
  title VARCHAR(140) NOT NULL,
  description TEXT NULL,
  inhale_seconds TINYINT UNSIGNED NOT NULL DEFAULT 4,
  hold_seconds TINYINT UNSIGNED NOT NULL DEFAULT 4,
  exhale_seconds TINYINT UNSIGNED NOT NULL DEFAULT 4,
  rounds TINYINT UNSIGNED NOT NULL DEFAULT 4,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_breathing_category (category_id),
  CONSTRAINT fk_breathing_category FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS affirmations (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  category_id BIGINT UNSIGNED NULL,
  text VARCHAR(500) NOT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_affirmations_category (category_id),
  CONSTRAINT fk_affirmations_category FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS journal_entries (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NOT NULL,
  mood ENUM('great', 'good', 'okay', 'low', 'stressed') NOT NULL,
  entry_text TEXT NOT NULL,
  entry_date DATE NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_journal_user_date (user_id, entry_date),
  CONSTRAINT fk_journal_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS sound_tracks (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  category_id BIGINT UNSIGNED NULL,
  title VARCHAR(140) NOT NULL,
  description VARCHAR(255) NULL,
  audio_url VARCHAR(500) NOT NULL,
  duration_seconds INT UNSIGNED NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_sounds_category (category_id),
  CONSTRAINT fk_sounds_category FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS api_tokens (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NOT NULL,
  token_hash CHAR(64) NOT NULL,
  expires_at DATETIME NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_api_tokens_hash (token_hash),
  KEY idx_api_tokens_user (user_id),
  KEY idx_api_tokens_expiry (expires_at),
  CONSTRAINT fk_api_tokens_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB;

INSERT IGNORE INTO categories (name, slug, kind, description) VALUES
  ('Calming breath', 'calming-breath', 'breathing', 'Short guided breathing practices'),
  ('Self compassion', 'self-compassion', 'affirmation', 'Gentle reminders for difficult days'),
  ('Nature sounds', 'nature-sounds', 'sound', 'Simple calming background audio');

INSERT INTO breathing_exercises (category_id, title, description, inhale_seconds, hold_seconds, exhale_seconds, rounds)
SELECT id, 'Box breathing', 'A simple, steady breathing pattern. Stop if you feel uncomfortable.', 4, 4, 4, 4
FROM categories WHERE slug = 'calming-breath'
AND NOT EXISTS (SELECT 1 FROM breathing_exercises WHERE title = 'Box breathing');

INSERT INTO breathing_exercises (category_id, title, description, inhale_seconds, hold_seconds, exhale_seconds, rounds)
SELECT id, 'Easy longer exhale', 'Breathe in gently, then let your exhale last a little longer. Return to normal breathing if uncomfortable.', 4, 0, 6, 5
FROM categories WHERE slug = 'calming-breath'
AND NOT EXISTS (SELECT 1 FROM breathing_exercises WHERE title = 'Easy longer exhale');

INSERT INTO breathing_exercises (category_id, title, description, inhale_seconds, hold_seconds, exhale_seconds, rounds)
SELECT id, 'Steady breathing', 'A gentle, even rhythm. Adjust the pace or stop whenever you need.', 4, 0, 4, 6
FROM categories WHERE slug = 'calming-breath'
AND NOT EXISTS (SELECT 1 FROM breathing_exercises WHERE title = 'Steady breathing');

INSERT INTO affirmations (category_id, text)
SELECT id, 'I can take this one moment at a time.'
FROM categories WHERE slug = 'self-compassion'
AND NOT EXISTS (SELECT 1 FROM affirmations WHERE text = 'I can take this one moment at a time.');

INSERT INTO affirmations (category_id, text)
SELECT id, 'Rest is a valid part of making progress.'
FROM categories WHERE slug = 'self-compassion'
AND NOT EXISTS (SELECT 1 FROM affirmations WHERE text = 'Rest is a valid part of making progress.');

INSERT INTO affirmations (category_id, text)
SELECT id, 'I am allowed to begin again, gently.'
FROM categories WHERE slug = 'self-compassion'
AND NOT EXISTS (SELECT 1 FROM affirmations WHERE text = 'I am allowed to begin again, gently.');

INSERT INTO affirmations (category_id, text)
SELECT category.id, suggestions.affirmation_text
FROM categories AS category
JOIN (
  SELECT 'I can give myself permission to pause.' AS affirmation_text
  UNION ALL SELECT 'My worth is not measured by my productivity.'
  UNION ALL SELECT 'Small steps are meaningful steps.'
  UNION ALL SELECT 'I deserve patience, including from myself.'
  UNION ALL SELECT 'I can ask for help when I need it.'
  UNION ALL SELECT 'I am learning, even when progress feels slow.'
  UNION ALL SELECT 'I can focus on what is within my control.'
  UNION ALL SELECT 'I do not have to solve everything today.'
  UNION ALL SELECT 'My feelings are valid, and they will change.'
  UNION ALL SELECT 'I can begin again without judging yesterday.'
  UNION ALL SELECT 'I am allowed to set boundaries that protect my energy.'
  UNION ALL SELECT 'Taking a break can help me return with care.'
  UNION ALL SELECT 'I bring strengths that are uniquely mine.'
  UNION ALL SELECT 'I can meet uncertainty one step at a time.'
  UNION ALL SELECT 'I am more than one difficult moment.'
  UNION ALL SELECT 'I can notice what is going well, however small.'
  UNION ALL SELECT 'I deserve kindness on ordinary days too.'
  UNION ALL SELECT 'I can choose a pace that supports my wellbeing.'
  UNION ALL SELECT 'Asking questions is part of learning.'
  UNION ALL SELECT 'I can celebrate effort, not only outcomes.'
  UNION ALL SELECT 'I am allowed to make room for joy.'
  UNION ALL SELECT 'I can learn from a challenge without defining myself by it.'
  UNION ALL SELECT 'I can take up space and share my perspective.'
  UNION ALL SELECT 'I do not need to be perfect to be proud of myself.'
  UNION ALL SELECT 'I can offer myself the same understanding I give a friend.'
) AS suggestions
WHERE category.slug = 'self-compassion'
AND NOT EXISTS (
  SELECT 1 FROM affirmations WHERE text = suggestions.affirmation_text
);

DELETE FROM sound_tracks WHERE title = 'Soft ambient tone';

INSERT INTO sound_tracks (category_id, title, description, audio_url, duration_seconds)
SELECT id, 'Gentle rain', 'Gentle steady rain, soft even drops, with no voices or music.', 'sounds/gentle-rain', 10
FROM categories WHERE slug = 'nature-sounds'
AND NOT EXISTS (SELECT 1 FROM sound_tracks WHERE title = 'Gentle rain');

INSERT INTO sound_tracks (category_id, title, description, audio_url, duration_seconds)
SELECT id, 'Slow ocean waves', 'Slow calm ocean waves rolling onto a sandy beach.', 'sounds/slow-ocean-waves', 10
FROM categories WHERE slug = 'nature-sounds'
AND NOT EXISTS (SELECT 1 FROM sound_tracks WHERE title = 'Slow ocean waves');

INSERT INTO sound_tracks (category_id, title, description, audio_url, duration_seconds)
SELECT id, 'Brown noise', 'Smooth deep brown noise with a warm low rumble.', 'sounds/brown-noise', 10
FROM categories WHERE slug = 'nature-sounds'
AND NOT EXISTS (SELECT 1 FROM sound_tracks WHERE title = 'Brown noise');

INSERT INTO sound_tracks (category_id, title, description, audio_url, duration_seconds)
SELECT id, 'Pink noise', 'Soft pink noise with a balanced, non-harsh sound.', 'sounds/pink-noise', 10
FROM categories WHERE slug = 'nature-sounds'
AND NOT EXISTS (SELECT 1 FROM sound_tracks WHERE title = 'Pink noise');

INSERT INTO sound_tracks (category_id, title, description, audio_url, duration_seconds)
SELECT id, 'Fan hum', 'A steady electric fan hum in a quiet bedroom.', 'sounds/fan-hum', 10
FROM categories WHERE slug = 'nature-sounds'
AND NOT EXISTS (SELECT 1 FROM sound_tracks WHERE title = 'Fan hum');

INSERT INTO sound_tracks (category_id, title, description, audio_url, duration_seconds)
SELECT id, 'Flowing stream', 'A small stream flowing gently over pebbles.', 'sounds/flowing-stream', 10
FROM categories WHERE slug = 'nature-sounds'
AND NOT EXISTS (SELECT 1 FROM sound_tracks WHERE title = 'Flowing stream');

INSERT INTO sound_tracks (category_id, title, description, audio_url, duration_seconds)
SELECT id, 'Night crickets', 'Quiet night ambience with soft, evenly spaced crickets.', 'sounds/night-crickets', 10
FROM categories WHERE slug = 'nature-sounds'
AND NOT EXISTS (SELECT 1 FROM sound_tracks WHERE title = 'Night crickets');

INSERT INTO sound_tracks (category_id, title, description, audio_url, duration_seconds)
SELECT id, 'Crackling fireplace', 'A warm fireplace with soft, gentle crackling and no voices.', 'sounds/crackling-fireplace', 10
FROM categories WHERE slug = 'nature-sounds'
AND NOT EXISTS (SELECT 1 FROM sound_tracks WHERE title = 'Crackling fireplace');
