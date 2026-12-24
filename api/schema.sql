CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  username TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE games (
  id SERIAL PRIMARY KEY,
  owner_id INT REFERENCES users(id),
  name TEXT NOT NULL,
  is_public BOOLEAN DEFAULT false,
  allow_http BOOLEAN DEFAULT false,
  map_data JSONB,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE assets (
  id BIGINT PRIMARY KEY,
  name TEXT,
  type TEXT,
  is_public BOOLEAN DEFAULT false,
  source TEXT,
  data JSONB
);

CREATE TABLE datastores (
  game_id INT,
  key TEXT,
  value JSONB,
  PRIMARY KEY (game_id, key)
);
