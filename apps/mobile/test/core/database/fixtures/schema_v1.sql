-- Frozen SQLite schema before the assistant (S081).
CREATE TABLE local_profiles (
  id TEXT NOT NULL PRIMARY KEY,
  display_name TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  CHECK (display_name IS NULL OR length(trim(display_name)) > 0)
);

CREATE TABLE diary_preferences (
  id TEXT NOT NULL PRIMARY KEY,
  food_enabled INTEGER NOT NULL DEFAULT 1 CHECK (food_enabled IN (0, 1)),
  water_enabled INTEGER NOT NULL DEFAULT 1 CHECK (water_enabled IN (0, 1)),
  quick_water_ml INTEGER NOT NULL DEFAULT 250 CHECK (quick_water_ml > 0),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE workout_programs (
  id TEXT NOT NULL PRIMARY KEY,
  payload TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT
);

CREATE TABLE workout_custom_exercises (
  id TEXT NOT NULL PRIMARY KEY,
  payload TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT
);

CREATE TABLE workout_occurrences (
  id TEXT NOT NULL PRIMARY KEY,
  payload TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT
);

CREATE TABLE workout_sessions (
  id TEXT NOT NULL PRIMARY KEY,
  payload TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT
);

CREATE TABLE workout_selection (
  id TEXT NOT NULL PRIMARY KEY,
  payload TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT
);

CREATE TABLE workout_favorites (
  id TEXT NOT NULL PRIMARY KEY,
  payload TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT
);

CREATE UNIQUE INDEX workout_favorite_key ON workout_favorites(json_extract(payload, '$.exercise_key'));

CREATE TABLE workout_sets (
  id TEXT NOT NULL PRIMARY KEY,
  session_id TEXT NOT NULL,
  exercise_id TEXT NOT NULL,
  position INTEGER NOT NULL CHECK (position >= 0),
  payload TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT,
  FOREIGN KEY (session_id) REFERENCES workout_sessions(id) ON DELETE CASCADE
);

CREATE UNIQUE INDEX workout_set_slot ON workout_sets(session_id, exercise_id, position) WHERE deleted_at IS NULL;

CREATE TABLE workout_device_state (
  session_id TEXT NOT NULL PRIMARY KEY REFERENCES workout_sessions(id) ON DELETE CASCADE,
  payload TEXT NOT NULL
);

CREATE TABLE workout_setup (
  id TEXT NOT NULL PRIMARY KEY,
  payload TEXT NOT NULL
);

CREATE TABLE workout_rest_preferences (
  id TEXT NOT NULL PRIMARY KEY,
  payload TEXT NOT NULL
);

CREATE TABLE progress_entries (
  id TEXT NOT NULL PRIMARY KEY,
  payload TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  deleted_at TEXT
);

CREATE TABLE nutrition_products (
  id TEXT NOT NULL PRIMARY KEY,
  payload TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT
);

CREATE TABLE nutrition_favorites (
  id TEXT NOT NULL PRIMARY KEY,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT,
  FOREIGN KEY (id) REFERENCES nutrition_products(id) ON DELETE CASCADE
);

CREATE TABLE nutrition_recent (
  product_id TEXT NOT NULL PRIMARY KEY,
  position INTEGER NOT NULL CHECK (position > 0),
  FOREIGN KEY (product_id) REFERENCES nutrition_products(id) ON DELETE CASCADE
);

CREATE TABLE nutrition_diary_entries (
  id TEXT NOT NULL PRIMARY KEY,
  diary_date TEXT NOT NULL,
  zone_id TEXT NOT NULL,
  offset_minutes INTEGER NOT NULL,
  meal TEXT NOT NULL,
  product_id TEXT,
  recipe_id TEXT,
  name_snapshot TEXT NOT NULL,
  grams REAL NOT NULL CHECK (grams > 0),
  portion_name TEXT,
  energy_kcal REAL,
  protein_g REAL,
  fat_g REAL,
  carbs_g REAL,
  completeness INTEGER NOT NULL DEFAULT 1,
  note TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT
);

CREATE INDEX nutrition_diary_day_idx ON nutrition_diary_entries(diary_date);

CREATE TABLE nutrition_water_entries (
  id TEXT NOT NULL PRIMARY KEY,
  diary_date TEXT NOT NULL,
  zone_id TEXT NOT NULL,
  offset_minutes INTEGER NOT NULL,
  volume_ml INTEGER NOT NULL CHECK (volume_ml > 0),
  recorded_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT
);

CREATE INDEX nutrition_water_day_idx ON nutrition_water_entries(diary_date);

CREATE TABLE nutrition_targets (
  id TEXT NOT NULL PRIMARY KEY,
  effective_from TEXT NOT NULL,
  effective_to TEXT,
  energy_kcal REAL NOT NULL,
  protein_g REAL NOT NULL,
  fat_g REAL NOT NULL,
  carbs_g REAL NOT NULL,
  water_ml INTEGER NOT NULL,
  source TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT
);

CREATE TABLE nutrition_recipes (
  id TEXT NOT NULL PRIMARY KEY,
  title TEXT NOT NULL,
  ingredients_payload TEXT NOT NULL,
  yield_grams REAL,
  yield_portions INTEGER,
  energy_kcal_per_100g REAL,
  protein_g_per_100g REAL,
  fat_g_per_100g REAL,
  carbs_g_per_100g REAL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  local_revision INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT
);
