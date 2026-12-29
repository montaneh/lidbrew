-- Aggregate daily counts only. Day boundaries are UTC+8.
CREATE TABLE IF NOT EXISTS downloads (
  day TEXT NOT NULL,
  version TEXT NOT NULL,
  channel TEXT NOT NULL CHECK(channel IN ('site','github','check')),
  language TEXT NOT NULL CHECK(language IN ('en','zh')),
  total INTEGER NOT NULL CHECK(total > 0),
  PRIMARY KEY(day,version,channel,language)
) WITHOUT ROWID;

CREATE VIEW IF NOT EXISTS download_summary AS
SELECT COALESCE(SUM(total),0) AS all_time,
       COALESCE(SUM(total) FILTER (WHERE day = date('now','+8 hours')),0) AS today,
       COALESCE(SUM(total) FILTER (WHERE day >= date('now','+8 hours','-6 days')),0) AS last_7_days,
       COALESCE(SUM(total) FILTER (WHERE day >= date('now','+8 hours','-29 days')),0) AS last_30_days,
       COALESCE(SUM(total) FILTER (WHERE channel = 'site'),0) AS website,
       COALESCE(SUM(total) FILTER (WHERE channel = 'github'),0) AS github
FROM downloads WHERE channel <> 'check';

CREATE VIEW IF NOT EXISTS download_days AS
SELECT day, version, channel, language, total
FROM downloads WHERE channel <> 'check'
ORDER BY day DESC, version, channel, language;
